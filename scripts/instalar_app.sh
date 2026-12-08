#!/bin/bash
# Instala o actualiza la app TCEE (main/APP.md) y la deja en Aplicaciones.
# La fabrica con las herramientas de desarrollo de Apple (las mismas que usa git y que Homebrew instala): swiftc, iconutil y
# codesign. Las pantallas no van dentro: la app las lee de main/app/ui cada vez que se abre, así que para ver un cambio en
# ellas basta con volver a abrirla (o pulsar ⌘R). Esta tarea solo hace falta la primera vez y cuando cambie main/app/mac.
# Deja todo lo que escribe en main/app/.instalacion.log (para que Claude pueda leerlo si algo falla).
# Desde la 0.14 (main/VISOR.md §8): compila TCEE.swift junto con app/mac/Visor/*.swift y, antes de
# tocar la app instalada, compila y corre las pruebas de app/mac/Pruebas; si no compilan o fallan, no instala nada.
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
TOOLCHAIN="$(cd "$(dirname "$SWIFTC")/../.." && pwd)"      # p. ej. /Library/Developer/CommandLineTools
SDK="$(xcrun --show-sdk-path 2>/dev/null)"
[ -n "$SDK" ] || fallo "No se encuentra el SDK de macOS de las herramientas de Apple (xcrun --show-sdk-path)."
echo "Compilador: $SWIFTC ($("$SWIFTC" --version 2>&1 | head -1))"
echo "SDK: $SDK ($(xcrun --show-sdk-version 2>/dev/null))"

# 2) Fabricarla en una carpeta temporal
TMP="$(mktemp -d "${TMPDIR:-/tmp}/tcee-app.XXXXXX")" || fallo "No se pudo crear una carpeta temporal."
trap 'rm -rf "$TMP"' EXIT
APP="$TMP/TCEE.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# Fuentes de la app: TCEE.swift y los módulos del visor propio (app/mac/Visor, desde la 0.14). swiftc los compila juntos, en
# un solo módulo; el orden no importa. Los módulos del visor no dependen de TCEE.swift (VISOR.md §4, I2).
FUENTES=("$FUENTE/TCEE.swift")
for f in "$FUENTE"/Visor/*.swift; do [ -f "$f" ] && FUENTES+=("$f"); done
SDK_USADO=""

# compilar [SDK]: fabrica el programa (para macOS 12 o posterior, como dice Info.plist) con el SDK indicado o, si no se
# indica, con el actual. El SDK se pasa siempre: el compilador llamado directamente (no a través de xcrun) ya no lo busca
# solo y falla con «unable to load standard library» (6/12/2026, Swift 6.3). Los mensajes del compilador salen en
# pantalla y quedan también en $TMP/errores.txt. Si compila, SDK_USADO dice con qué SDK (lo usan las pruebas del paso 2b).
compilar() {
  local sdk="${1:-$SDK}"
  SDKROOT="$sdk" "$SWIFTC" -O -parse-as-library -target "$(uname -m)-apple-macos12.0" -sdk "$sdk" \
    "${FUENTES[@]}" -o "$APP/Contents/MacOS/TCEE" > "$TMP/errores.txt" 2>&1
  local r=$?
  cat "$TMP/errores.txt"
  [ $r -eq 0 ] && SDK_USADO="$sdk"
  return $r
}

echo ""
echo "Fabricando la app (${#FUENTES[@]} ficheros de Swift)…"
LISTO=""
compilar "" && LISTO=1

# Arreglo 1. Las herramientas de Apple traen la definición de SwiftBridging en swift/bridging.modulemap; algunas
# actualizaciones dejan atrás la antigua, swift/module.modulemap, y las dos chocan («redefinition of module
# 'SwiftBridging'»). Con permiso del usuario, la antigua se aparta con otro nombre (no se borra; se puede deshacer).
VIEJO="$TOOLCHAIN/usr/include/swift/module.modulemap"
NUEVO="$TOOLCHAIN/usr/include/swift/bridging.modulemap"
if [ -z "$LISTO" ] && grep -q "redefinition of module 'SwiftBridging'" "$TMP/errores.txt" && [ -f "$VIEJO" ] && [ -f "$NUEVO" ]; then
  echo ""
  echo "────────────────────────────────────────────────────────────────────"
  echo "El fallo no está en la app: las herramientas de desarrollo de Apple de este Mac"
  echo "tienen dos ficheros que definen lo mismo y chocan entre sí:"
  echo "  · $VIEJO (del $(stat -f '%Sm' -t '%d/%m/%Y' "$VIEJO" 2>/dev/null))"
  echo "  · $NUEVO (del $(stat -f '%Sm' -t '%d/%m/%Y' "$NUEVO" 2>/dev/null))"
  echo "Sobra el primero: las versiones actuales usan el segundo, y alguna actualización dejó el antiguo."
  echo "Arreglo: cambiarle el nombre al primero. No se borra nada y se puede deshacer."
  echo "Pide la contraseña de tu Mac (la de entrar en él); al escribirla no se ve nada: es normal."
  echo ""
  printf '%s' "¿Lo aparto ahora? Escribe s y pulsa Intro (cualquier otra respuesta: no): "
  read -r RESPUESTA
  echo "$RESPUESTA"    # para que la respuesta quede también en el registro
  if [ "$RESPUESTA" = "s" ] || [ "$RESPUESTA" = "S" ]; then
    APARTADO="$VIEJO.antiguo-$(date +%Y%m%d-%H%M%S)"
    if sudo mv "$VIEJO" "$APARTADO"; then
      echo "Apartado como $APARTADO"
      echo "(Para deshacerlo: sudo mv \"$APARTADO\" \"$VIEJO\")"
      echo ""
      echo "Vuelvo a fabricar la app…"
      compilar "" && LISTO=1
    else
      echo "No se pudo apartar (¿contraseña incorrecta?). No he tocado nada."
    fi
  else
    echo "No he tocado nada."
  fi
fi

CHOQUE=""; [ -z "$LISTO" ] && grep -q "redefinition of module 'SwiftBridging'" "$TMP/errores.txt" && CHOQUE=1

# Arreglo 2. Si con el SDK actual no se puede, se prueba con los otros SDK de macOS instalados
# (no si sigue el choque del arreglo 1, que falla con todos)
if [ -z "$LISTO" ] && [ -z "$CHOQUE" ] && [ -n "$SDK" ]; then
  REAL="$(cd "$SDK" 2>/dev/null && pwd -P)"
  for OTRO in "$(dirname "$SDK")"/MacOSX*.sdk; do
    [ -d "$OTRO" ] || continue
    [ "$(cd "$OTRO" && pwd -P)" = "$REAL" ] && continue      # el de por defecto ya se probó
    echo ""
    echo "Pruebo con otro SDK de los instalados: $(basename "$OTRO")…"
    if compilar "$OTRO"; then
      LISTO=1
      echo "Fabricada con $(basename "$OTRO")."
      echo "Aviso: con el SDK actual ($(basename "$SDK")) no se pudo. La app funciona, pero conviene fabricarla con el actual:"
      echo "díselo a Claude (el registro está en main/app/.instalacion.log)."
      break
    fi
  done
fi

if [ -z "$LISTO" ]; then
  echo ""
  echo "Diagnóstico (para Claude):"
  echo "  SDK instalados: $(ls "$(dirname "$SDK")" 2>&1 | tr '\n' ' ')"
  echo "  $TOOLCHAIN/usr/include/swift:"
  ls -la "$TOOLCHAIN/usr/include/swift" 2>&1 | sed 's/^/    /'
  if [ -n "$CHOQUE" ]; then
    fallo "No se pudo fabricar la app: sigue el choque de las herramientas de Apple. Vuelve a ejecutar la tarea
   y, cuando pregunte si aparta el fichero antiguo, responde s."
  fi
  if grep -qE "unable to load standard library|not supported by the compiler" "$TMP/errores.txt"; then
    fallo "No se pudo fabricar la app: el compilador no carga su biblioteca básica con ningún SDK instalado.
   Díselo a Claude (el registro está en main/app/.instalacion.log)."
  fi
  fallo "No se pudo fabricar la app (el error está justo encima)."
fi

# 2b) Pruebas al instalar del visor propio (main/VISOR.md §8; desde la 0.14): un programa aparte con app/mac/Visor y
#     app/mac/Pruebas (sin TCEE.swift), con el mismo compilador y SDK que la app. Si no compila o alguna prueba falla, se para
#     aquí, antes de tocar la app instalada: sigue la versión anterior.
PRUEBAS=()
for f in "$FUENTE"/Visor/*.swift "$FUENTE"/Pruebas/*.swift; do [ -f "$f" ] && PRUEBAS+=("$f"); done
if ls "$FUENTE"/Pruebas/*.swift >/dev/null 2>&1; then
  echo ""
  echo "Pruebas del visor…"
  SDKROOT="$SDK_USADO" "$SWIFTC" -Onone -parse-as-library -target "$(uname -m)-apple-macos12.0" -sdk "$SDK_USADO" \
    "${PRUEBAS[@]}" -o "$TMP/pruebas-visor" > "$TMP/errores-pruebas.txt" 2>&1
  R=$?
  cat "$TMP/errores-pruebas.txt"
  [ $R -eq 0 ] || fallo "Las pruebas del visor no compilan (el error está justo encima). No se ha instalado nada: sigue la versión anterior."
  "$TMP/pruebas-visor" || fallo "Fallan pruebas del visor (justo encima). No se ha instalado nada: sigue la versión anterior."
fi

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

# 4) Lo que usa la Mesa para guardar las marcas en el mismo PDF, como Acrobat (PyMuPDF; 0.9). Si falla, la app funciona igual:
#    solo la Mesa no podrá guardar en el PDF hasta que se instale.
echo ""
bash "$MAIN/scripts/instalar_mesa.sh" || echo "Aviso: la Mesa no podrá guardar las marcas en el PDF hasta que esto se instale (repite la tarea)."

echo ""
echo "✅ TCEE $VERSION está en $DESTINO y se abre ahora."
echo "   Para tenerla en el Dock: con la app abierta, clic derecho en su icono del Dock › Opciones › Mantener en el Dock."
echo "   Cuando cambien sus pantallas no hace falta repetir esta tarea: basta con volver a abrirla o pulsar ⌘R."
open "$DESTINO/TCEE.app"
