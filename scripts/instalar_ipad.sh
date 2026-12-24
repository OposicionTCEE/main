#!/bin/bash
# Prueba la app TCEE del iPad en el simulador de Xcode (desde la 0.58, F6; main/VISOR.md §13). Tarea de VS Code «Probar la app
# en el simulador de iPad».
# La fabrica sin proyecto de Xcode, con swiftc para el simulador: el núcleo del visor de app/mac/Visor, tal cual (la lista,
# app/ipad/nucleo.txt), y app/ipad, en un solo módulo; con PDFium para el simulador (versión y sumas en app/ipad/pdfium.conf:
# se descarga una vez a ~/.tcee/pdfium, la misma versión que el Mac). Arma TCEE.app con su Info.plist y la firma para este Mac
# (el simulador no pide más); elige un iPad del simulador (el de la otra vez, si sigue; si no hay ninguno, crea uno), lo
# arranca, instala la app, copia a sus Documentos unos PDF compilados de temas (solo al simulador: nunca a git) y la abre.
# Desde la 0.60, con MuPDF para guardar las marcas en el PDF: scripts/instalar_mupdf_ios.sh lo fabrica desde sus fuentes la
# primera vez (app/ipad/mupdf.conf; unos minutos) y lo prueba en este Mac antes de usarlo; si no puede, la app se fabrica sin
# guardar. Los PDF de sus Documentos con marcas guardadas por la app ya no se pisan al volver a lanzar la tarea.
# No toca la app del Mac. Deja todo lo que escribe en main/app/.ipad.log (para que Claude pueda leerlo si algo falla); lo que
# diga la app al abrirse, en ~/.tcee/ipad-salida.log, y su registro, en ~/.tcee/ipad.log.
# Uso (desde la carpeta TCEE): bash main/scripts/instalar_ipad.sh

MAIN="$(cd "$(dirname "$0")/.." && pwd)"
TCEE="$(cd "$MAIN/.." && pwd)"
VISOR="$MAIN/app/mac/Visor"
FUENTE="$MAIN/app/ipad"
REGISTRO="$MAIN/app/.ipad.log"
mkdir -p "$MAIN/app"
exec > >(tee "$REGISTRO") 2>&1

ID_APP="es.oposiciontcee.ipad"
MINIMO="17.0"                                   # iPadOS mínimo (Info.plist, MinimumOSVersion)
ESPERA="${TCEE_IPAD_ESPERA:-6}"                 # segundos que se mira si la app sigue abierta (la simulación los baja)
CARPETA_IPAD="$HOME/.tcee/ipad"
SALIDA_APP="$HOME/.tcee/ipad-salida.log"

fallo() { echo ""; echo "❌ $1"; echo "   (Registro completo en main/app/.ipad.log: Claude puede leerlo.)"; exit 1; }
suma() { shasum -a 256 "$1" 2>/dev/null | cut -d' ' -f1; }
bytes() { wc -c < "$1" 2>/dev/null | tr -d ' '; }
# un texto para un plist (& < >) y, después, para la sustitución de sed (| & \)
para_plist() { printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' | sed 's/[|&\\]/\\&/g'; }

echo "Probar la app TCEE en el simulador de iPad · $(date '+%d/%m/%Y %H:%M')"
echo "Carpeta TCEE: $TCEE"
echo "macOS $(sw_vers -productVersion 2>/dev/null) · $(uname -m)"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/tcee-ipad.XXXXXX")" || fallo "No se pudo crear una carpeta temporal."
trap 'rm -rf "$TMP"' EXIT

# 1) Xcode con el simulador de iOS. Las herramientas de la línea de órdenes no bastan: el simulador viene con Xcode. Si
#    xcode-select apunta a otras, se usa el Xcode de Aplicaciones solo para esta tarea (DEVELOPER_DIR), sin cambiar nada del Mac
#    (ni pedir la contraseña).
sdk_simulador() { xcrun --sdk iphonesimulator --show-sdk-path 2>"$TMP/xcrun.txt"; }
SDK=""
if [ -n "${DEVELOPER_DIR:-}" ] || xcode-select -p >/dev/null 2>&1; then SDK="$(sdk_simulador)"; fi
if [ -z "$SDK" ] && [ -z "${DEVELOPER_DIR:-}" ]; then
  for X in /Applications/Xcode.app "$HOME/Applications/Xcode.app" /Applications/Xcode*.app "$HOME/Applications"/Xcode*.app; do
    [ -d "$X/Contents/Developer" ] || continue
    export DEVELOPER_DIR="$X/Contents/Developer"
    SDK="$(sdk_simulador)"
    if [ -n "$SDK" ]; then
      echo "Uso el Xcode de $X solo para esta tarea (xcode-select apunta a otras herramientas: no lo cambio)."
      break
    fi
    unset DEVELOPER_DIR
  done
fi
if [ -z "$SDK" ]; then
  cat "$TMP/xcrun.txt" 2>/dev/null
  if grep -qi "license" "$TMP/xcrun.txt" 2>/dev/null; then
    fallo "Falta aceptar la licencia de Xcode: abre Xcode una vez, pulsa «Agree» (Aceptar) y espera a que acabe de instalar
   lo que pida; después vuelve a lanzar esta tarea."
  fi
  fallo "No encuentro Xcode con el simulador de iOS. Abre Xcode una vez (en Xcode › Settings › Components tiene que estar
   descargado el de iOS) y vuelve a lanzar esta tarea."
fi
SWIFTC="$(xcrun --sdk iphonesimulator --find swiftc 2>/dev/null)"
[ -n "$SWIFTC" ] || fallo "Xcode está, pero sin el compilador de Swift para el simulador (swiftc)."
SDK_VERSION="$(xcrun --sdk iphonesimulator --show-sdk-version 2>/dev/null)"
echo "Compilador: $SWIFTC ($("$SWIFTC" --version 2>&1 | head -1))"
echo "SDK del simulador: $SDK ($SDK_VERSION)"
ARQ="$(uname -m)"
case "$ARQ" in
  arm64) OBJETIVO="arm64-apple-ios$MINIMO-simulator" ;;
  x86_64) OBJETIVO="x86_64-apple-ios$MINIMO-simulator" ;;
  *) fallo "No sé fabricar la app para el simulador en un Mac con procesador $ARQ." ;;
esac

# 2) PDFium para el simulador (main/VISOR.md §10 y §13). Vive en ~/.tcee/pdfium/<versión>-ios-simulator-arm64/. Si su biblioteca
#    no está o no es la apuntada, se saca del paquete de esa carpeta y, si tampoco está o no tiene su suma, se descarga una vez
#    de GitHub (bblanchon/pdfium-binaries) y se comprueba. El paquete trae PDFium como lib/pdfium.framework (o
#    lib/libpdfium.dylib). La suma de la biblioteca de dentro se apunta la primera vez (biblioteca.sha256). Se copia a una
#    carpeta temporal con su nombre de instalación en @rpath, firmada, y se enlaza por su ruta; las cabeceras, a $TMP/CPDFium con
#    un mapa de módulo (Visor/Motor.swift lo importa como «CPDFium»). Si algo no cuadra, la app se fabrica sin PDFium: se abre,
#    pero no puede abrir PDF, y lo dice.
PDFIUM_LISTO=""
PDFIUM_MOTIVO="falta app/ipad/pdfium.conf"
PDFIUM_TEXTO=""
ENLACE=()
TIPO_PDFIUM=""
if [ -f "$FUENTE/pdfium.conf" ]; then
  VERSION_MAC="$(. "$MAIN/app/mac/pdfium.conf" 2>/dev/null; printf '%s' "${PDFIUM_VERSION:-}")"
  # shellcheck source=../app/ipad/pdfium.conf
  . "$FUENTE/pdfium.conf"
  if [ -n "$VERSION_MAC" ] && [ "$VERSION_MAC" != "$PDFIUM_VERSION" ]; then
    echo "Aviso: el PDFium del iPad ($PDFIUM_VERSION) no es el del Mac ($VERSION_MAC). Funciona igual, pero díselo a Claude."
  fi
  PDFIUM_MOTIVO=""
  DIR="$HOME/.tcee/pdfium/${PDFIUM_VERSION//\//-}-ios-simulator-arm64"
  biblioteca() {
    if [ -d "$DIR/lib/pdfium.framework" ]; then
      local b="$DIR/lib/pdfium.framework/pdfium" e
      if [ ! -f "$b" ]; then
        e="$(plutil -extract CFBundleExecutable raw -o - "$DIR/lib/pdfium.framework/Info.plist" 2>/dev/null)"
        [ -n "$e" ] && b="$DIR/lib/pdfium.framework/$e"
      fi
      [ -f "$b" ] && printf '%s' "$b"
    elif [ -f "$DIR/lib/libpdfium.dylib" ]; then
      printf '%s' "$DIR/lib/libpdfium.dylib"
    fi
  }
  if [ "$ARQ" != "arm64" ]; then
    PDFIUM_MOTIVO="este Mac no tiene chip de Apple ($ARQ) y el paquete es para el simulador arm64"
  else
    mkdir -p "$DIR"
    PAQ="$DIR/$PDFIUM_PAQUETE_SIMULADOR"
    ESPERADA="$PDFIUM_SHA256_BIBLIOTECA_SIMULADOR"
    [ -n "$ESPERADA" ] || ESPERADA="$(cat "$DIR/biblioteca.sha256" 2>/dev/null)"
    BIB="$(biblioteca)"
    if [ -z "$BIB" ] || [ -z "$ESPERADA" ] || [ "$(suma "$BIB")" != "$ESPERADA" ]; then
      [ -n "$BIB" ] && [ -n "$ESPERADA" ] && echo "PDFium: la biblioteca de ${DIR/#$HOME/~} no cumple su suma; la saco otra vez del paquete."
      if [ "$(suma "$PAQ")" != "$PDFIUM_SHA256_SIMULADOR" ]; then
        echo ""
        echo "Descargando PDFium para el simulador ($PDFIUM_PAQUETE_SIMULADOR, versión $PDFIUM_VERSION, $PDFIUM_BYTES_SIMULADOR bytes)"
        echo "de github.com/bblanchon/pdfium-binaries…"
        curl -fsSL --max-time 300 -o "$PAQ.parcial" "$PDFIUM_URL_BASE/$PDFIUM_PAQUETE_SIMULADOR" && mv -f "$PAQ.parcial" "$PAQ"
        rm -f "$PAQ.parcial"
        [ -f "$PAQ" ] && echo "Descargado: $(bytes "$PAQ") bytes, sha256 $(suma "$PAQ")"
      fi
      if [ "$(suma "$PAQ")" = "$PDFIUM_SHA256_SIMULADOR" ]; then
        rm -rf "$DIR/lib" "$DIR/include" "$DIR/licenses"
        tar -xzf "$PAQ" -C "$DIR" 2>&1
        BIB="$(biblioteca)"
        if [ -n "$BIB" ] && [ -z "$PDFIUM_SHA256_BIBLIOTECA_SIMULADOR" ]; then
          suma "$BIB" > "$DIR/biblioteca.sha256"
          ESPERADA="$(cat "$DIR/biblioteca.sha256")"
          echo "Sacado del paquete: la suma de su biblioteca ($(basename "$BIB"), $(bytes "$BIB") bytes) es $ESPERADA."
          echo "Queda apuntada en ${DIR/#$HOME/~}/biblioteca.sha256 (Claude la fijará en app/ipad/pdfium.conf)."
        fi
      else
        PDFIUM_MOTIVO="el paquete no está o no coincide con su suma de app/ipad/pdfium.conf"
      fi
    fi
    BIB="$(biblioteca)"
    if [ -n "$BIB" ] && [ -n "$ESPERADA" ] && [ "$(suma "$BIB")" = "$ESPERADA" ]; then
      INC="$DIR/include"
      [ -f "$INC/fpdfview.h" ] || INC="$DIR/lib/pdfium.framework/Headers"
      if [ ! -f "$INC/fpdfview.h" ]; then
        PDFIUM_MOTIVO="el paquete no trae las cabeceras (include/fpdfview.h)"
      else
        xattr -cr "$DIR" 2>/dev/null        # sin la marca de «descargado de internet»
        mkdir -p "$TMP/CPDFium" "$TMP/Frameworks"
        cp "$INC"/*.h "$TMP/CPDFium/"
        # sin «link»: la biblioteca se enlaza por su ruta (abajo), sea marco o dylib
        cat > "$TMP/CPDFium/module.modulemap" <<'MAPA'
module CPDFium [system] {
    header "fpdfview.h"
    header "fpdf_edit.h"
    header "fpdf_text.h"
    header "fpdf_doc.h"
    header "fpdf_annot.h"
    export *
}
MAPA
        if [ -d "$DIR/lib/pdfium.framework" ]; then
          TIPO_PDFIUM="framework"
          cp -R "$DIR/lib/pdfium.framework" "$TMP/Frameworks/"
          COPIA="$TMP/Frameworks/pdfium.framework/$(basename "$BIB")"
          NOMBRE_ID="@rpath/pdfium.framework/$(basename "$BIB")"
          FIRMAR="$TMP/Frameworks/pdfium.framework"
        else
          TIPO_PDFIUM="dylib"
          cp "$BIB" "$TMP/Frameworks/libpdfium.dylib"
          COPIA="$TMP/Frameworks/libpdfium.dylib"
          NOMBRE_ID="@rpath/libpdfium.dylib"
          FIRMAR="$COPIA"
        fi
        ANTES_ID="$(otool -D "$COPIA" 2>/dev/null | sed -n 2p)"
        if [ "$ANTES_ID" != "$NOMBRE_ID" ]; then
          install_name_tool -id "$NOMBRE_ID" "$COPIA" 2>&1
          echo "PDFium: su nombre de instalación era «$ANTES_ID»; la copia de la app lleva «$NOMBRE_ID»."
        fi
        if codesign --force --sign - --timestamp=none "$FIRMAR" >/dev/null 2>&1; then
          ENLACE=(-I "$TMP/CPDFium" -Xlinker "$COPIA")
          PDFIUM_LISTO=1
          PDFIUM_TEXTO="$PDFIUM_VERSION_LARGA ($PDFIUM_VERSION)"
          echo ""
          echo "PDFium $PDFIUM_TEXTO para el simulador ($TIPO_PDFIUM), en ${DIR/#$HOME/~}"
          otool -l "$COPIA" 2>/dev/null | grep -A4 LC_BUILD_VERSION | grep -E 'platform|minos|sdk' | sed 's/^ */   /'
        else
          PDFIUM_MOTIVO="no se pudo firmar la copia de PDFium"
        fi
      fi
    elif [ -z "$PDFIUM_MOTIVO" ]; then
      PDFIUM_MOTIVO="la biblioteca no está o no coincide con su suma"
    fi
  fi
fi

# 2b) MuPDF para guardar las marcas (desde la 0.60; main/VISOR.md §10b y §13): scripts/instalar_mupdf_ios.sh fabrica la primera
#     vez, desde sus fuentes, las bibliotecas estáticas para el simulador y guardar.c (app/mac/MuPDF), y antes las prueba en
#     este Mac (tienen que guardar como Python). Nunca hace fallar la tarea: si dice que no, la app se fabrica sin guardar.
MUPDF_LISTO=""
MUPDF_TEXTO=""
MUPDF_MOTIVO=""
ENLACE_MUPDF=()
if [ -f "$FUENTE/mupdf.conf" ]; then
  # shellcheck source=../app/ipad/mupdf.conf
  MUPDF_VERSION_IPAD="$(. "$FUENTE/mupdf.conf"; printf '%s' "$MUPDF_VERSION")"
  bash "$MAIN/scripts/instalar_mupdf_ios.sh" "$MINIMO" 2>&1 | tee "$TMP/mupdf.txt"
  SIMU_MUPDF="${TCEE_MUPDF_IOS_DIR:-$HOME/.tcee/mupdf-ios}/$MUPDF_VERSION_IPAD/simulador"
  if tail -1 "$TMP/mupdf.txt" | grep -q '^MuPDF del iPad: sí' && [ -f "$SIMU_MUPDF/guardar.o" ] \
     && [ -f "$SIMU_MUPDF/libmupdf.a" ] && [ -f "$SIMU_MUPDF/libmupdf-third.a" ]; then
    MUPDF_LISTO=1
    MUPDF_TEXTO="$MUPDF_VERSION_IPAD"
    ENLACE_MUPDF=(-I "$MAIN/app/mac/MuPDF" -Xlinker "$SIMU_MUPDF/guardar.o" -Xlinker "$SIMU_MUPDF/libmupdf.a"
                  -Xlinker "$SIMU_MUPDF/libmupdf-third.a" -lc++)
  else
    MUPDF_MOTIVO="$(tail -1 "$TMP/mupdf.txt" | sed -n 's/^MuPDF del iPad: no (\(.*\))\..*/\1/p')"
    [ -n "$MUPDF_MOTIVO" ] || MUPDF_MOTIVO="no se pudo preparar (más arriba, en el registro)"
  fi
else
  MUPDF_MOTIVO="falta app/ipad/mupdf.conf"
fi

# 3) Fabricarla. El núcleo del visor (app/ipad/nucleo.txt) y app/ipad, en un módulo; en el modo de Swift 5, como la app del
#    Mac (en el 6, el núcleo no compilaría tal cual). Si con PDFium no compila, se prueba sin él (Visor/Motor.swift compila igual
#    sin el módulo CPDFium: I8) y el error de antes queda en el registro para Claude. Desde la 0.60, igual con MuPDF: si con él
#    no compila, sin él (MarcasTactil.swift compila igual sin el módulo CMuPDFGuardar).
FUENTES=()
while read -r NOMBRE || [ -n "$NOMBRE" ]; do
  NOMBRE="$(printf '%s' "$NOMBRE" | tr -d '[:space:]')"
  case "$NOMBRE" in ''|'#'*) continue ;; esac
  [ -f "$VISOR/$NOMBRE.swift" ] || fallo "app/ipad/nucleo.txt nombra app/mac/Visor/$NOMBRE.swift, que no existe."
  FUENTES+=("$VISOR/$NOMBRE.swift")
done < "$FUENTE/nucleo.txt"
N_NUCLEO=${#FUENTES[@]}
[ "$N_NUCLEO" -gt 0 ] || fallo "app/ipad/nucleo.txt no nombra ningún fichero del núcleo."
for f in "$FUENTE"/*.swift; do [ -f "$f" ] && FUENTES+=("$f"); done
APP="$TMP/TCEE.app"
mkdir -p "$APP"

compilar() {
  local enlace=()
  [ -n "$PDFIUM_LISTO" ] && enlace=("${ENLACE[@]}" -Xlinker -rpath -Xlinker @executable_path/Frameworks)
  [ -n "$MUPDF_LISTO" ] && enlace+=("${ENLACE_MUPDF[@]}")
  SDKROOT="$SDK" "$SWIFTC" -O -parse-as-library -swift-version 5 -module-name TCEE -target "$OBJETIVO" -sdk "$SDK" \
    "${FUENTES[@]}" "${enlace[@]}" -o "$APP/TCEE" > "$TMP/errores.txt" 2>&1
  local r=$?
  cat "$TMP/errores.txt"
  return $r
}

echo ""
echo "Fabricando la app del iPad ($N_NUCLEO ficheros del núcleo del visor y $((${#FUENTES[@]} - N_NUCLEO)) de app/ipad, para $OBJETIVO)…"
LISTO=""
compilar && LISTO=1
if [ -z "$LISTO" ] && [ -n "$MUPDF_LISTO" ]; then
  MUPDF_LISTO=""
  MUPDF_MOTIVO="con MuPDF no compilaba (el error está más arriba, en el registro)"
  echo ""
  echo "Pruebo sin MuPDF (la app no guardará las marcas)…"
  compilar && LISTO=1
fi
if [ -z "$LISTO" ] && [ -n "$PDFIUM_LISTO" ]; then
  PDFIUM_LISTO=""
  PDFIUM_MOTIVO="con PDFium no compilaba (el error está más arriba, en el registro)"
  echo ""
  echo "Pruebo sin PDFium…"
  compilar && LISTO=1
fi
[ -n "$LISTO" ] || fallo "No se pudo fabricar la app del iPad (el error está justo encima). No se ha tocado el simulador.
   Díselo a Claude: el registro está en main/app/.ipad.log."

# 4) El paquete de la app: Info.plist (de app/ipad/Info.plist, en binario, como lo deja Xcode), PkgInfo, PDFium y sus licencias
#    (BSD-3 pide el aviso junto al binario), y la firma de este Mac (ad hoc: al simulador le basta)
VERSION="$(tr -d '[:space:]' < "$MAIN/app/mac/VERSION" 2>/dev/null)"; [ -n "$VERSION" ] || VERSION="0.0"
[ -n "$PDFIUM_LISTO" ] || PDFIUM_TEXTO="no: $PDFIUM_MOTIVO"
sed -e "s|__VERSION__|$(para_plist "$VERSION")|g" -e "s|__MINIMO__|$MINIMO|g" -e "s|__PLATAFORMA__|iPhoneSimulator|g" \
  -e "s|__PLATAFORMA_DT__|iphonesimulator|g" -e "s|__SDK_NOMBRE__|iphonesimulator$(para_plist "$SDK_VERSION")|g" \
  -e "s|__SDK_VERSION__|$(para_plist "$SDK_VERSION")|g" -e "s|__PDFIUM__|$(para_plist "$PDFIUM_TEXTO")|g" \
  "$FUENTE/Info.plist" > "$APP/Info.plist" || fallo "No se pudo preparar Info.plist."
plutil -lint "$APP/Info.plist" >/dev/null || fallo "Info.plist no es válido."
plutil -convert binary1 "$APP/Info.plist" || fallo "No se pudo pasar Info.plist a binario."
printf 'APPL????' > "$APP/PkgInfo"
if [ -n "$PDFIUM_LISTO" ]; then
  mkdir -p "$APP/Frameworks" "$APP/PDFium"
  if [ "$TIPO_PDFIUM" = "framework" ]; then
    cp -R "$TMP/Frameworks/pdfium.framework" "$APP/Frameworks/" || fallo "No se pudo meter PDFium en la app."
  else
    cp "$TMP/Frameworks/libpdfium.dylib" "$APP/Frameworks/" || fallo "No se pudo meter PDFium en la app."
  fi
  cp -R "$DIR/LICENSE" "$DIR/VERSION" "$DIR/licenses" "$APP/PDFium/" 2>/dev/null
else
  echo ""
  echo "Aviso: la app se fabrica sin PDFium ($PDFIUM_MOTIVO). Se abrirá, pero no podrá abrir PDF:"
  echo "díselo a Claude (el registro está en main/app/.ipad.log)."
fi
if [ -n "$MUPDF_LISTO" ]; then
  # 0.60: MuPDF va dentro del programa (estático); su licencia, la AGPL, junto a él, como la de PDFium
  mkdir -p "$APP/MuPDF"
  cp "$SIMU_MUPDF/COPYING" "$APP/MuPDF/COPYING" 2>/dev/null
  echo "MuPDF $MUPDF_TEXTO, dentro de la app (para guardar las marcas en el PDF)."
else
  echo ""
  echo "Aviso: la app se fabrica sin MuPDF ($MUPDF_MOTIVO). Las marcas se harán y se verán, pero no se guardarán en el PDF:"
  echo "díselo a Claude (el registro está en main/app/.ipad.log)."
fi
codesign --force --sign - --timestamp=none "$APP" >/dev/null 2>&1 || fallo "No se pudo firmar la app."
echo "App fabricada: TCEE $VERSION para iPad (simulador; iPadOS $MINIMO o posterior)."

# 5) Un iPad del simulador: el de la otra vez (~/.tcee/ipad/simulador), si sigue; si no, uno ya arrancado; si no, el de iPadOS
#    más nuevo, mejor un iPad Pro de 13 pulgadas. Si no hay ningún iPad, se crea uno («iPad para TCEE») con el iPadOS más nuevo.
cat > "$TMP/elegir.py" <<'PY'
import json, re, sys
datos = json.load(open(sys.argv[1]))
antes = sys.argv[2].strip() if len(sys.argv) > 2 else ''
lista = []
for runtime, aparatos in datos.get('devices', {}).items():
    m = re.search(r'SimRuntime\.iOS-(\d+)-(\d+)', runtime)
    if not m:
        continue
    version = (int(m.group(1)), int(m.group(2)))
    for d in aparatos:
        nombre = d.get('name', '')
        if d.get('isAvailable', True) is False or 'iPad' not in nombre + d.get('deviceTypeIdentifier', ''):
            continue
        puntos = (3 if 'Pro' in nombre else 2 if 'Air' in nombre else 0 if 'mini' in nombre else 1) * 10 + ('13' in nombre)
        lista.append((d.get('state') == 'Booted', version, puntos, nombre, d.get('udid', ''), d.get('state', '')))
if lista:
    arrancados = [x for x in lista if x[0]]
    previo = [x for x in lista if x[4] == antes]
    if previo and (previo[0][0] or not arrancados):
        x = previo[0]
    else:
        x = sorted(arrancados or lista, key=lambda y: (y[1], y[2], y[3]))[-1]
    print('\t'.join([x[4], x[3], '%d.%d' % x[1], x[5]]))
PY
cat > "$TMP/crear.py" <<'PY'
import json, sys
datos = json.load(open(sys.argv[1]))
mejor = None
for r in datos.get('runtimes', []):
    if r.get('platform') != 'iOS' or r.get('isAvailable') is False:
        continue
    version = tuple(int(p) for p in str(r.get('version', '0')).split('.') if p.isdigit())
    for t in r.get('supportedDeviceTypes', []):
        nombre = t.get('name', '')
        if t.get('productFamily') != 'iPad' and 'iPad' not in nombre:
            continue
        puntos = (3 if 'Pro' in nombre else 2 if 'Air' in nombre else 0 if 'mini' in nombre else 1) * 10 + ('13' in nombre)
        clave = (version, puntos, nombre)
        if mejor is None or clave > mejor[0]:
            mejor = (clave, r.get('identifier', ''), t.get('identifier', ''), nombre, r.get('version', ''))
if mejor:
    print('\t'.join(mejor[1:]))
PY
command -v python3 >/dev/null 2>&1 || fallo "Falta python3, que traen las herramientas de Xcode (sirve para leer la lista de
   simuladores). Abre Xcode una vez y vuelve a lanzar esta tarea."
xcrun simctl list devices available --json > "$TMP/aparatos.json" 2>"$TMP/simctl.txt" || {
  cat "$TMP/simctl.txt"
  fallo "No puedo hablar con el simulador (xcrun simctl). Abre Xcode una vez, deja que acabe de instalar lo que pida y
   vuelve a lanzar esta tarea."
}
ELEGIDO="$(python3 "$TMP/elegir.py" "$TMP/aparatos.json" "$(cat "$CARPETA_IPAD/simulador" 2>/dev/null)")"
if [ -z "$ELEGIDO" ]; then
  xcrun simctl list runtimes --json > "$TMP/sistemas.json" 2>/dev/null
  CREAR="$(python3 "$TMP/crear.py" "$TMP/sistemas.json")"
  [ -n "$CREAR" ] || fallo "En este Mac no hay ningún simulador de iPad ni de iOS. En Xcode › Settings › Components, descarga
   el de iOS y vuelve a lanzar esta tarea."
  SISTEMA="$(printf '%s' "$CREAR" | cut -f1)"
  TIPO="$(printf '%s' "$CREAR" | cut -f2)"
  echo "No hay ningún iPad en el simulador: creo uno («iPad para TCEE», $(printf '%s' "$CREAR" | cut -f3), iPadOS $(printf '%s' "$CREAR" | cut -f4))."
  NUEVO="$(xcrun simctl create "iPad para TCEE" "$TIPO" "$SISTEMA" 2>"$TMP/crear.txt")" || {
    cat "$TMP/crear.txt"
    fallo "No se pudo crear un iPad en el simulador."
  }
  xcrun simctl list devices available --json > "$TMP/aparatos.json" 2>/dev/null
  ELEGIDO="$(python3 "$TMP/elegir.py" "$TMP/aparatos.json" "$NUEVO")"
  [ -n "$ELEGIDO" ] || fallo "Creé el iPad del simulador, pero no aparece en la lista de Xcode."
fi
UDID="$(printf '%s' "$ELEGIDO" | cut -f1)"
NOMBRE_IPAD="$(printf '%s' "$ELEGIDO" | cut -f2)"
SISTEMA_IPAD="$(printf '%s' "$ELEGIDO" | cut -f3)"
ESTADO="$(printf '%s' "$ELEGIDO" | cut -f4)"
mkdir -p "$CARPETA_IPAD"
printf '%s\n' "$UDID" > "$CARPETA_IPAD/simulador"
echo ""
echo "Simulador: $NOMBRE_IPAD, iPadOS $SISTEMA_IPAD$([ "$ESTADO" = "Booted" ] && echo " (ya arrancado)")"

# 6) Arrancarlo, enseñarlo y esperar a que acabe de arrancar (como mucho 4 minutos)
if [ "$ESTADO" != "Booted" ]; then
  echo "Arrancando el simulador (la primera vez puede tardar un par de minutos)…"
  if ! xcrun simctl boot "$UDID" > "$TMP/arranque.txt" 2>&1; then
    grep -qi "current state: Booted" "$TMP/arranque.txt" || { cat "$TMP/arranque.txt"; fallo "El simulador no ha podido arrancar."; }
  fi
fi
# 0.58.1: enseñar el iPad. Xcode 27 ya no trae la app Simulator: la sustituye Device Hub (com.apple.dt.Devices), que pone a la
# vista un simulador concreto con el enlace devices://device/open?id=<UDID> (como Expo, octubre de 2026). Primero, la app
# Simulator del Xcode que se usa, si la trae (Xcode 26 o anterior); si no, Device Hub con el enlace o, si no lo entiende, por su
# identificador. En la primera prueba, el 23/12/2026 con Xcode 27.3, se buscaba solo Simulator y no salió ninguna ventana. Si
# nada vale, se dice cómo abrirlo a mano. Se llama otra vez al final, para traerlo delante con la app ya abierta
DEV="${DEVELOPER_DIR:-$(xcode-select -p 2>/dev/null)}"
VISOR_IPAD=""
ensenar_ipad() {
  if [ -d "$DEV/Applications/Simulator.app" ] && open "$DEV/Applications/Simulator.app" --args -CurrentDeviceUDID "$UDID" 2>/dev/null; then
    VISOR_IPAD="la app Simulator"
  elif open "devices://device/open?id=$UDID" 2>/dev/null || open -b com.apple.dt.Devices 2>/dev/null; then
    VISOR_IPAD="Device Hub"
  else
    return 1
  fi
}
if ensenar_ipad; then
  echo "Para verlo: $VISOR_IPAD."
else
  echo "Aviso: no encuentro Device Hub ni la app Simulator para enseñarte el iPad. Ábrelo tú: en Xcode, Xcode › Open Developer"
  echo "   Tool › Device Hub (o Simulator, con un Xcode anterior al 27), y elige allí el $NOMBRE_IPAD."
fi
xcrun simctl bootstatus "$UDID" -b > "$TMP/estado.txt" 2>&1 &
ESPERANDO=$!
SEGUNDOS=0
while kill -0 "$ESPERANDO" 2>/dev/null; do
  sleep 1
  SEGUNDOS=$((SEGUNDOS + 1))
  if [ "$SEGUNDOS" -ge 240 ]; then
    kill "$ESPERANDO" 2>/dev/null
    fallo "El simulador no acabó de arrancar en 4 minutos. Cierra Device Hub (o la app Simulator) y vuelve a lanzar la tarea."
  fi
done
wait "$ESPERANDO" || { tail -5 "$TMP/estado.txt"; fallo "El simulador no ha podido arrancar (justo encima)."; }

# 7) Instalar la app (la de antes, cerrada primero)
xcrun simctl terminate "$UDID" "$ID_APP" >/dev/null 2>&1
xcrun simctl install "$UDID" "$APP" > "$TMP/instalar.txt" 2>&1 || {
  cat "$TMP/instalar.txt"
  fallo "El simulador no ha aceptado la app (el motivo está justo encima)."
}
echo "Instalada en el simulador."

# 8) Unos PDF de prueba en sus Documentos: los compilados de los temas (temario/Ejercicio-*/Parte-*/X.Y.N/X.Y.N.pdf), como mucho
#    cuatro: el más pequeño, el más grande y dos de en medio (por tamaño, siempre los mismos). Solo si no están ya iguales; lo
#    demás de sus Documentos no se toca. Son del usuario: van al simulador de este Mac, nunca a git.
#    Desde la 0.60, la app guarda marcas en ellos: se apunta la suma de cada copia que se pone (Library/tcee-copias.tsv, en
#    los datos de la app) y la que ya no la tiene (cambiada en la app: con marcas guardadas) no se pisa. Las puestas antes de
#    la 0.60 no tienen suma apuntada: entonces la app aún no guardaba, así que se pueden poner al día.
DATOS="$(xcrun simctl get_app_container "$UDID" "$ID_APP" data 2>/dev/null)"
{ [ -n "$DATOS" ] && [ -d "$DATOS" ]; } || fallo "No encuentro la carpeta de datos de la app en el simulador."
DOCS="$DATOS/Documents"
mkdir -p "$DOCS"
LISTA="$TMP/temas.txt"
: > "$LISTA"
for f in "$TCEE"/temario/Ejercicio-*/Parte-*/*/*.pdf; do
  [ -f "$f" ] || continue
  [ "$(basename "$f" .pdf)" = "$(basename "$(dirname "$f")")" ] || continue
  printf '%s\t%s\n' "$(bytes "$f")" "$f" >> "$LISTA"
done
sort -n "$LISTA" > "$LISTA.orden"
N=$(wc -l < "$LISTA.orden" | tr -d ' ')
if [ "$N" -eq 0 ]; then
  echo "Aviso: no he encontrado PDF compilados de temas: la lista de la app saldrá vacía (se pueden añadir con la app"
  echo "Archivos del simulador, En mi iPad › TCEE)."
else
  if [ "$N" -le 4 ]; then INDICES="$(seq 1 "$N")"; else INDICES="1 $(( (N + 2) / 3 )) $(( (2 * N + 2) / 3 )) $N"; fi
  COPIADOS=0
  YA=0
  CON_MARCAS=0
  TOTAL=0
  COPIAS="$DATOS/Library/tcee-copias.tsv"
  mkdir -p "$DATOS/Library"
  touch "$COPIAS"
  apuntada() { awk -F'\t' -v n="$1" '$1 == n { s = $2 } END { print s }' "$COPIAS"; }
  apuntar() {   # apuntar NOMBRE SUMA: la suma de la copia que se acaba de poner (o de la que ya estaba igual)
    awk -F'\t' -v n="$1" '$1 != n' "$COPIAS" > "$COPIAS.nuevo" && printf '%s\t%s\n' "$1" "$2" >> "$COPIAS.nuevo" \
      && mv -f "$COPIAS.nuevo" "$COPIAS"
  }
  for i in $INDICES; do
    f="$(sed -n "${i}p" "$LISTA.orden" | cut -f2-)"
    [ -n "$f" ] || continue
    NOMBRE_PDF="$(basename "$f")"
    DESTINO="$DOCS/$NOMBRE_PDF"
    if cmp -s "$f" "$DESTINO"; then
      YA=$((YA + 1))
      [ "$(apuntada "$NOMBRE_PDF")" = "$(suma "$DESTINO")" ] || apuntar "$NOMBRE_PDF" "$(suma "$DESTINO")"
    elif [ -f "$DESTINO" ] && [ -n "$(apuntada "$NOMBRE_PDF")" ] && [ "$(apuntada "$NOMBRE_PDF")" != "$(suma "$DESTINO")" ]; then
      CON_MARCAS=$((CON_MARCAS + 1))      # cambiado en la app (marcas guardadas): no se pisa
    elif cp -f "$f" "$DESTINO"; then
      COPIADOS=$((COPIADOS + 1))
      apuntar "$NOMBRE_PDF" "$(suma "$DESTINO")"
    fi
    TOTAL=$((TOTAL + $(bytes "$f")))
  done
  echo "PDF de prueba en los Documentos de la app: $((COPIADOS + YA + CON_MARCAS)) de temas ($COPIADOS copiados ahora, $YA que ya"
  echo "estaban iguales y $CON_MARCAS con marcas guardadas en la app, que no se tocan; $((TOTAL / 1048576)) MB en total)."
fi

# 9) Abrirla. Lo que diga al abrirse (si le falta una biblioteca, antes de arrancar) va a ~/.tcee/ipad-salida.log; si a los
#    pocos segundos ya no está abierta, se enseña eso y el informe del fallo que deja macOS.
mkdir -p "$(dirname "$SALIDA_APP")"
: > "$SALIDA_APP"
: > "$TMP/inicio"
LANZADA="$(SIMCTL_CHILD_MallocSpaceEfficient=1 xcrun simctl launch --stdout="$SALIDA_APP" --stderr="$SALIDA_APP" "$UDID" "$ID_APP" 2>&1)"
echo "$LANZADA"
PID="${LANZADA##*: }"
case "$PID" in
  ''|*[!0-9]*) fallo "El simulador no ha podido abrir la app (el motivo está justo encima)." ;;
esac
sleep "$ESPERA"
if ! kill -0 "$PID" 2>/dev/null; then
  echo ""
  echo "La app se ha cerrado al abrirse. Lo que dijo:"
  tail -20 "$SALIDA_APP" | sed 's/^/   /'
  find "$HOME/Library/Logs/DiagnosticReports" -name 'TCEE*' -newer "$TMP/inicio" 2>/dev/null | while read -r INFORME; do
    grep -q "$UDID" "$INFORME" 2>/dev/null || continue
    echo "Informe del fallo: $INFORME"
    grep -E 'Library not loaded|Symbol not found|"termination"|"exception"|Fatal error|[Rr]eason' "$INFORME" | head -20 | sed 's/^/   /'
  done
  fallo "La app del iPad se cierra al abrirse (lo que dijo está justo encima). Díselo a Claude."
fi
[ -n "$VISOR_IPAD" ] && ensenar_ipad

echo ""
echo "✅ La app TCEE $VERSION del iPad está abierta en el simulador ($NOMBRE_IPAD, iPadOS $SISTEMA_IPAD)$([ -n "$VISOR_IPAD" ] && echo ", a la vista en $VISOR_IPAD")."
echo "   Qué probar (main/APP.md §21, «0.60.1»; el ratón hace de dedo). Abre un PDF de la lista: a la derecha, la paleta."
echo "   1. Resaltador: pulsa el rotulador y arrastra el ratón por una frase: se resalta al soltar. Púlsalo otra vez: sus"
echo "      colores y «Resaltar», «Subrayar» o «Tachar». Con él puesto, la página se desplaza con dos dedos en el trackpad."
echo "   2. Nota: pulsa el bocadillo y haz clic en un margen: sale la nota y su ventanita; escribe y «Hecho». Arrástrala."
echo "   3. Texto: pulsa el cuadro con la T y haz clic en la página; escribe encima y pulsa «Listo» (o haz clic fuera). Un clic"
echo "      lo elige: arrástralo para moverlo o tira del asa de la derecha para ensancharlo; doble clic, para escribir otra vez."
echo "   4. Deshacer: las flechas de abajo de la paleta (o ⌘Z y ⇧⌘Z) deshacen y rehacen cada paso, también tras guardar."
echo "   5. Guardar, como en la 0.60: vuelve a la lista y abre otra vez el PDF: todo sigue ahí, ya en el PDF."
echo "   Si ⌘Z o ⌘S no hacen nada, puede que Device Hub no pase ese atajo a la app: usa las flechas de la paleta o cambia de"
echo "   pestaña."
echo "   Registro de la app: ~/.tcee/ipad.log. Cuando acabes, díselo a Claude."
