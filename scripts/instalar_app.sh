#!/bin/bash
# Instala o actualiza la app TCEE (main/APP.md) y la deja en Aplicaciones.
# La fabrica con las herramientas de desarrollo de Apple (las mismas que usa git y que Homebrew instala): swiftc, iconutil y
# codesign. Las pantallas no van dentro: la app las lee de main/app/ui cada vez que se abre, así que para ver un cambio en
# ellas basta con volver a abrirla (o pulsar ⌘R). Esta tarea solo hace falta la primera vez y cuando cambie main/app/mac.
# Deja todo lo que escribe en main/app/.instalacion.log (para que Claude pueda leerlo si algo falla).
# Uso (desde la carpeta TCEE): bash main/scripts/instalar_app.sh

MAIN="$(cd "$(dirname "$0")/.." && pwd)"
TCEE="$(cd "$MAIN/.." && pwd)"
FUENTE="$MAIN/app/mac"
REGISTRO="$MAIN/app/.instalacion.log"
mkdir -p "$MAIN/app"
exec > >(tee "$REGISTRO") 2>&1

fallo() { echo ""; echo "❌ $1"; echo "   (Registro completo en main/app/.instalacion.log: Claude puede leerlo.)"; exit 1; }

echo "Instalar o actualizar la app TCEE · $(date '+%d/%m/%Y %H:%M')"
echo "Carpeta TCEE: $TCEE"
echo "macOS $(sw_vers -productVersion 2>/dev/null) · $(uname -m)"

# 1) Herramientas de Apple («xcode-select -p» dice si están: /usr/bin/swiftc existe siempre, aunque no lo estén)
if ! xcode-select -p >/dev/null 2>&1; then
  echo ""
  echo "Faltan las herramientas de desarrollo de Apple. Se abre su instalador:"
  echo "acepta, espera a que termine (unos minutos) y vuelve a ejecutar esta tarea."
  xcode-select --install 2>/dev/null
  exit 1
fi
SWIFTC="$(xcrun --find swiftc 2>/dev/null)"
[ -n "$SWIFTC" ] || fallo "Las herramientas de Apple están, pero sin el compilador de Swift (swiftc)."
echo "Compilador: $SWIFTC ($("$SWIFTC" --version 2>&1 | head -1))"

# 2) Fabricarla en una carpeta temporal
TMP="$(mktemp -d "${TMPDIR:-/tmp}/tcee-app.XXXXXX")" || fallo "No se pudo crear una carpeta temporal."
trap 'rm -rf "$TMP"' EXIT
APP="$TMP/TCEE.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo ""
echo "Fabricando la app…"
"$SWIFTC" -O -parse-as-library "$FUENTE/TCEE.swift" -o "$APP/Contents/MacOS/TCEE" || fallo "No se pudo fabricar la app (el error está justo encima)."

VERSION="$(tr -d '[:space:]' < "$FUENTE/VERSION" 2>/dev/null)"; [ -n "$VERSION" ] || VERSION="0.1.0"
RAIZ_XML="$(printf '%s' "$TCEE" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g')"
sed -e "s|__VERSION__|$VERSION|g" -e "s|__RAIZ__|$(printf '%s' "$RAIZ_XML" | sed 's/[|&\\]/\\&/g')|g" \
  "$FUENTE/Info.plist" > "$APP/Contents/Info.plist" || fallo "No se pudo preparar Info.plist."
plutil -lint "$APP/Contents/Info.plist" >/dev/null || fallo "Info.plist no es válido."

if ! iconutil -c icns "$FUENTE/TCEE.iconset" -o "$APP/Contents/Resources/TCEE.icns" 2>/dev/null; then
  echo "Aviso: no se pudo preparar el icono; la app funcionará con el icono genérico."
fi

# firma local (sin ella, macOS no deja abrir una app recién fabricada en un Mac con chip de Apple)
codesign --force --sign - "$APP" >/dev/null 2>&1 || fallo "No se pudo firmar la app."

# 3) Ponerla en Aplicaciones (la de todo el Mac si se puede; si no, la del usuario)
DESTINO="/Applications"
[ -w "$DESTINO" ] || { DESTINO="$HOME/Applications"; mkdir -p "$DESTINO"; }
if pgrep -x TCEE >/dev/null 2>&1; then   # si estaba abierta, se cierra antes de cambiarla (no guarda nada: solo lee)
  pkill -x TCEE
  for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -x TCEE >/dev/null 2>&1 || break; sleep 0.3; done
fi
rm -rf "$DESTINO/TCEE.app" || fallo "No se pudo quitar la versión anterior de $DESTINO/TCEE.app."
mv "$APP" "$DESTINO/TCEE.app" || fallo "No se pudo copiar la app a $DESTINO."
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DESTINO/TCEE.app" >/dev/null 2>&1

echo ""
echo "✅ TCEE $VERSION está en $DESTINO y se abre ahora."
echo "   Para tenerla en el Dock: con la app abierta, clic derecho en su icono del Dock › Opciones › Mantener en el Dock."
echo "   Cuando cambien sus pantallas no hace falta repetir esta tarea: basta con volver a abrirla o pulsar ⌘R."
open "$DESTINO/TCEE.app"
