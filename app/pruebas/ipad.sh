#!/bin/bash
# Prueba de scripts/instalar_ipad.sh (0.58, F6; main/VISOR.md §13) sin Mac (en la nube): un Mac simulado con Xcode, su
# simulador y sus órdenes de mentira (xcrun, simctl, swiftc, codesign, plutil, otool, install_name_tool, curl, open, uname,
# xcode-select…), unos PDF de temas falsos y un paquete de PDFium falso con la forma del de verdad (lib/pdfium.framework o, en
# otro caso, lib/libpdfium.dylib). Cada caso mira el código de salida, qué se pasa a swiftc (el núcleo de app/ipad/nucleo.txt
# y app/ipad, sin la vista del Mac ni TCEE.swift ni Pruebas; para el simulador, en el modo de Swift 5; con PDFium, el módulo
# CPDFium y la biblioteca por su ruta con su rpath), el paquete TCEE.app que instala (Info.plist en binario, con la escena y lo
# que dice de PDFium; PDFium y sus licencias dentro; firmado), el iPad elegido, los PDF copiados a sus Documentos y cómo se
# abre (y qué dice si se cae; desde la 0.59, también qué dice que hay que probar). No compila Swift de verdad: eso solo se ve
# en el Mac (VISOR.md §11 y §13).
# Desde la 0.60, MuPDF: scripts/instalar_mupdf_ios.sh, de mentira (el de verdad, en app/pruebas/mupdf_ios.sh), dice que sí y
# deja sus ficheros (o, con SIM_MUPDF=no o sin chip de Apple, que no); cada caso mira si swiftc lleva el módulo CMuPDFGuardar,
# guardar.o y las dos bibliotecas con -lc++ (y, si con MuPDF no compila, que se fabrica sin él), si la app lleva su licencia,
# y que los PDF con marcas guardadas en la app no se pisan al volver a lanzar la tarea.
# Uso: bash app/pruebas/ipad.sh   (sale con 0 si todo está bien)

set -u
MAIN="$(cd "$(dirname "$0")/../.." && pwd)"
SIM="$(mktemp -d "${TMPDIR:-/tmp}/sim-ipad.XXXXXX")"
limpiar() {
  [ -f "$SIM/vivos.txt" ] && while read -r p; do kill "$p" 2>/dev/null; done < "$SIM/vivos.txt"
  rm -rf "$SIM"
}
trap limpiar EXIT
mkdir -p "$SIM/bin" "$SIM/home" "$SIM/sdk/iPhoneSimulator.sdk" "$SIM/TCEE/main/scripts" "$SIM/TCEE/main/app/mac"
cp -r "$MAIN/app/mac/Visor" "$SIM/TCEE/main/app/mac/Visor"
cp "$MAIN/app/mac/VERSION" "$MAIN/app/mac/pdfium.conf" "$SIM/TCEE/main/app/mac/"
cp -r "$MAIN/app/ipad" "$SIM/TCEE/main/app/ipad"
cp -r "$MAIN/app/mac/MuPDF" "$SIM/TCEE/main/app/mac/MuPDF"
cp "$MAIN/scripts/instalar_ipad.sh" "$SIM/TCEE/main/scripts/"
# 0.60: el MuPDF del iPad, de mentira: sus ficheros donde los deja el de verdad, o que no (SIM_MUPDF=no, sin chip de Apple)
cat > "$SIM/TCEE/main/scripts/instalar_mupdf_ios.sh" <<FALSO
#!/bin/bash
echo "instalar_mupdf_ios \$*" >> "$SIM/llamadas.txt"
. "\$(dirname "\$0")/../app/ipad/mupdf.conf"
if [ "\${SIM_MUPDF:-si}" = "no" ] || [ "\$(uname -m)" != "arm64" ]; then
  echo "MuPDF del iPad: no (simulado: no se pudo). La app del iPad se fabrica sin guardar las marcas en el PDF."
  exit 0
fi
D="\${TCEE_MUPDF_IOS_DIR:-\$HOME/.tcee/mupdf-ios}/\$MUPDF_VERSION/simulador"
mkdir -p "\$D"
for f in guardar.o libmupdf.a libmupdf-third.a COPYING; do echo "\$f falso" > "\$D/\$f"; done
echo "MuPDF del iPad: sí (MuPDF \$MUPDF_VERSION desde sus fuentes, para el simulador; \$D)"
FALSO
chmod +x "$SIM/TCEE/main/scripts/instalar_mupdf_ios.sh"
MUPDF_VERSION_IPAD="$(. "$MAIN/app/ipad/mupdf.conf"; echo "$MUPDF_VERSION")"
VERSION="$(tr -d '[:space:]' < "$MAIN/app/mac/VERSION")"
NUCLEO="$(grep -v '^#' "$MAIN/app/ipad/nucleo.txt" | tr -d ' ' | grep -v '^$')"

# Los paquetes de PDFium falsos: con el marco (como el de verdad, según bblanchon) y con la biblioteca suelta
hacer_paquete() {   # hacer_paquete CARPETA TIPO
  local P="$1"
  mkdir -p "$P/include" "$P/licenses"
  if [ "$2" = "marco" ]; then
    mkdir -p "$P/lib/pdfium.framework"
    echo "biblioteca falsa (marco)" > "$P/lib/pdfium.framework/pdfium"
    printf '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0"><dict><key>CFBundleExecutable</key><string>pdfium</string></dict></plist>\n' \
      > "$P/lib/pdfium.framework/Info.plist"
  else
    mkdir -p "$P/lib"
    echo "biblioteca falsa (dylib)" > "$P/lib/libpdfium.dylib"
  fi
  for h in fpdfview.h fpdf_edit.h fpdf_text.h fpdf_doc.h fpdf_annot.h fpdf_formfill.h; do echo "/* $h falsa */" > "$P/include/$h"; done
  echo "licencia falsa" > "$P/LICENSE"; echo "pdfium falsa" > "$P/licenses/pdfium.txt"
  printf 'MAJOR=160\nMINOR=0\nBUILD=8193\nPATCH=0\n' > "$P/VERSION"
  (cd "$P" && tar -czf "$3" LICENSE VERSION lib include licenses)
}
hacer_paquete "$SIM/p-marco" marco "$SIM/paquete-marco.tgz"
hacer_paquete "$SIM/p-dylib" dylib "$SIM/paquete-dylib.tgz"
echo "esto no es el paquete" > "$SIM/paquete-malo.tgz"
CONF="$SIM/TCEE/main/app/ipad/pdfium.conf"
cp "$CONF" "$SIM/pdfium.conf.original"
# shellcheck disable=SC1090
. "$CONF"
DIRPDF="$SIM/home/.tcee/pdfium/${PDFIUM_VERSION//\//-}-ios-simulator-arm64"
poner_conf() {      # el pdfium.conf del Mac simulado, con la suma del paquete falso de ese tipo
  local paquete="$SIM/paquete-$1.tgz"
  sed -e "s|^PDFIUM_SHA256_SIMULADOR=.*|PDFIUM_SHA256_SIMULADOR=\"$(sha256sum "$paquete" | cut -d' ' -f1)\"|" \
      -e "s|^PDFIUM_BYTES_SIMULADOR=.*|PDFIUM_BYTES_SIMULADOR=$(wc -c < "$paquete" | tr -d ' ')|" \
      -e "s|^PDFIUM_SHA256_BIBLIOTECA_SIMULADOR=.*|PDFIUM_SHA256_BIBLIOTECA_SIMULADOR=\"\"|" \
      "$SIM/pdfium.conf.original" > "$CONF"
  cp "$paquete" "$SIM/paquete-actual.tgz"
}

# Los simuladores: aparatos (con dos iPad de iPadOS 27.3, uno de 26.2 y un iPhone) y sistemas (para crear uno)
cat > "$SIM/aparatos.json" <<'EOF'
{"devices": {
 "com.apple.CoreSimulator.SimRuntime.iOS-27-3": [
  {"udid": "UDID-IPHONE", "isAvailable": true, "name": "iPhone 17", "state": "Shutdown",
   "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType.iPhone-17"},
  {"udid": "UDID-AIR11", "isAvailable": true, "name": "iPad Air 11-inch (M3)", "state": "Shutdown",
   "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType.iPad-Air-11-inch-M3"},
  {"udid": "UDID-PRO13", "isAvailable": true, "name": "iPad Pro 13-inch (M5)", "state": "Shutdown",
   "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType.iPad-Pro-13-inch-M5-12GB"}],
 "com.apple.CoreSimulator.SimRuntime.iOS-26-2": [
  {"udid": "UDID-VIEJO", "isAvailable": true, "name": "iPad Pro 13-inch (M4)", "state": "Shutdown",
   "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType.iPad-Pro-13-inch-M4-8GB"}],
 "com.apple.CoreSimulator.SimRuntime.watchOS-12-3": [
  {"udid": "UDID-RELOJ", "isAvailable": true, "name": "Apple Watch Series 11 (46mm)", "state": "Shutdown",
   "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType.Apple-Watch-Series-11-46mm"}]
}}
EOF
sed 's/"udid": "UDID-AIR11", "isAvailable": true, "name": "iPad Air 11-inch (M3)", "state": "Shutdown"/"udid": "UDID-AIR11", "isAvailable": true, "name": "iPad Air 11-inch (M3)", "state": "Booted"/' \
  "$SIM/aparatos.json" > "$SIM/aparatos-arrancado.json"
cat > "$SIM/aparatos-sin-ipad.json" <<'EOF'
{"devices": {"com.apple.CoreSimulator.SimRuntime.iOS-27-3": [
  {"udid": "UDID-IPHONE", "isAvailable": true, "name": "iPhone 17", "state": "Shutdown",
   "deviceTypeIdentifier": "com.apple.CoreSimulator.SimDeviceType.iPhone-17"}]}}
EOF
echo '{"devices": {}}' > "$SIM/aparatos-vacio.json"
cat > "$SIM/sistemas.json" <<'EOF'
{"runtimes": [
 {"identifier": "com.apple.CoreSimulator.SimRuntime.iOS-27-3", "platform": "iOS", "version": "27.3", "isAvailable": true,
  "supportedDeviceTypes": [
   {"identifier": "com.apple.CoreSimulator.SimDeviceType.iPhone-17", "name": "iPhone 17", "productFamily": "iPhone"},
   {"identifier": "com.apple.CoreSimulator.SimDeviceType.iPad-mini-A17-Pro", "name": "iPad mini (A17 Pro)", "productFamily": "iPad"},
   {"identifier": "com.apple.CoreSimulator.SimDeviceType.iPad-Pro-13-inch-M5-12GB", "name": "iPad Pro 13-inch (M5)", "productFamily": "iPad"}]},
 {"identifier": "com.apple.CoreSimulator.SimRuntime.watchOS-12-3", "platform": "watchOS", "version": "12.3", "isAvailable": true,
  "supportedDeviceTypes": []}
]}
EOF
echo '{"runtimes": []}' > "$SIM/sistemas-vacio.json"

# Las órdenes de mentira
E="$SIM/estado"
cat > "$SIM/bin/xcrun" <<EOF
#!/bin/bash
echo "xcrun \$*" >> "$SIM/llamadas.txt"
if [ "\$1" = "--sdk" ]; then
  shift 2
  if [ -n "\${SIM_SIN_SDK:-}" ] && [ ! -d "\${DEVELOPER_DIR:-/no-existe}" ]; then
    echo 'xcrun: error: SDK "iphonesimulator" cannot be located' >&2; exit 1
  fi
  [ -n "\${SIM_LICENCIA:-}" ] && { echo "You have not agreed to the Xcode license agreements. Please run 'sudo xcodebuild -license'." >&2; exit 69; }
  case "\$1" in
    --show-sdk-path) echo "$SIM/sdk/iPhoneSimulator.sdk" ;;
    --show-sdk-version) echo "27.3" ;;
    --find) echo "$SIM/bin/swiftc" ;;
  esac
  exit 0
fi
[ "\$1" = "simctl" ] && { shift; exec "$SIM/bin/simctl-falso" "\$@"; }
exit 0
EOF
cat > "$SIM/bin/simctl-falso" <<EOF
#!/bin/bash
E="$E"
mkdir -p "\$E"
echo "simctl \$*" >> "$SIM/llamadas.txt"
case "\$1" in
  list)
    [ -n "\${SIM_SIMCTL_ROTO:-}" ] && { echo "CoreSimulatorService connection became invalid" >&2; exit 1; }
    case "\$2" in
      devices) cat "\$E/aparatos.json" ;;
      runtimes) cat "\$E/sistemas.json" ;;
    esac ;;
  create)
    python3 - "\$E/aparatos.json" "\$2" "\$3" "\$4" <<'PY'
import json, sys
ruta, nombre, tipo, sistema = sys.argv[1:5]
datos = json.load(open(ruta))
datos.setdefault('devices', {}).setdefault(sistema, []).append(
    {'udid': 'UDID-NUEVO', 'isAvailable': True, 'name': nombre, 'state': 'Shutdown', 'deviceTypeIdentifier': tipo})
json.dump(datos, open(ruta, 'w'))
PY
    echo "UDID-NUEVO" ;;
  boot)
    [ -f "\$E/arrancado-\$2" ] && { echo "Unable to boot device in current state: Booted" >&2; exit 149; }
    : > "\$E/arrancado-\$2" ;;
  bootstatus) : > "\$E/arrancado-\$2"; echo "Device already booted, nothing to do." ;;
  terminate) exit 0 ;;
  install)
    [ -n "\${SIM_FALLO_INSTALAR:-}" ] && { echo "An error was encountered processing the command (domain=IXErrorDomain, code=13)" >&2; exit 1; }
    rm -rf "\$E/instalada-\$2"; mkdir -p "\$E/instalada-\$2"; cp -R "\$3" "\$E/instalada-\$2/" ;;
  get_app_container)
    [ -d "\$E/instalada-\$2" ] || exit 2
    mkdir -p "\$E/datos-\$2"; echo "\$E/datos-\$2" ;;
  launch)
    salida=""; for a in "\$@"; do case "\$a" in --stdout=*) salida="\${a#--stdout=}" ;; esac; done
    shift \$((\$# - 2)); udid="\$1"; id="\$2"
    echo "lanzar \$udid \$id MallocSpaceEfficient=\${SIMCTL_CHILD_MallocSpaceEfficient:-}" >> "$SIM/llamadas.txt"
    if [ -n "\${SIM_SE_CAE:-}" ]; then
      echo "dyld[4242]: Library not loaded: @rpath/pdfium.framework/pdfium" >> "\$salida"
      mkdir -p "\$HOME/Library/Logs/DiagnosticReports"
      printf '{"procPath" : "/Users/x/Library/Developer/CoreSimulator/Devices/%s/data/Containers/Bundle/Application/X/TCEE.app/TCEE",\n"termination" : {"namespace":"DYLD","indicator":"Library missing"}}\n' "\$udid" \
        > "\$HOME/Library/Logs/DiagnosticReports/TCEE-2026-12-23-120000.ips"
      ( : ) & muerto=\$!; wait \$muerto
      echo "\$id: \$muerto"
    else
      sleep 30 >/dev/null 2>&1 & vivo=\$!
      echo "\$vivo" >> "$SIM/vivos.txt"
      echo "\$id: \$vivo"
    fi ;;
esac
exit 0
EOF
cat > "$SIM/bin/swiftc" <<EOF
#!/bin/bash
[ "\$1" = "--version" ] && { echo "Apple Swift version 6.4 (simulado)"; exit 0; }
echo "swiftc \$*" >> "$SIM/llamadas.txt"
salida=""; prev=""; mapa=""; con_mupdf=""
for a in "\$@"; do
  [ "\$prev" = "-o" ] && salida="\$a"
  if [ "\$prev" = "-I" ]; then
    case "\$a" in
      */MuPDF) cp "\$a/module.modulemap" "$SIM/mapa-mupdf.txt" ;;
      *) mapa="\$a/module.modulemap" ;;
    esac
  fi
  case "\$a" in */guardar.o) con_mupdf=1 ;; esac
  prev="\$a"
done
[ -n "\${SIM_FALLO_SWIFT:-}" ] && { echo "AppTCEE.swift:1:1: error: simulado"; exit 1; }
[ -n "\$con_mupdf" ] && [ -n "\${SIM_FALLO_CON_MUPDF:-}" ] && { echo "ld: error: simulado con MuPDF"; exit 1; }
if [ -n "\$mapa" ]; then
  cp "\$mapa" "$SIM/mapa.txt"
  [ -n "\${SIM_FALLO_CON_PDFIUM:-}" ] && { echo "ld: error: simulado con PDFium"; exit 1; }
fi
echo binario > "\$salida"
EOF
cat > "$SIM/bin/plutil" <<'EOF'
#!/usr/bin/env python3
import plistlib, sys
a = sys.argv[1:]
if a[0] == '-lint':
    plistlib.load(open(a[1], 'rb'))
    print(a[1] + ': OK')
elif a[0] == '-convert' and a[1] == 'binary1':
    d = plistlib.load(open(a[2], 'rb'))
    plistlib.dump(d, open(a[2], 'wb'), fmt=plistlib.FMT_BINARY)
elif a[0] == '-extract':
    d = plistlib.load(open(a[-1], 'rb'))
    print(d[a[1]], end='')
EOF
cat > "$SIM/bin/otool" <<EOF
#!/bin/bash
echo "otool \$*" >> "$SIM/llamadas.txt"
case "\$1" in
  -D) echo "\$2:"
      if [ -n "\${SIM_OTRO_ID:-}" ]; then echo "./libpdfium.dylib"
      else case "\$2" in *libpdfium.dylib) echo "@rpath/libpdfium.dylib" ;; *) echo "@rpath/pdfium.framework/pdfium" ;; esac; fi ;;
  -l) printf 'Load command 9\n      cmd LC_BUILD_VERSION\n  cmdsize 32\n platform 7\n    minos 15.0\n      sdk 26.0\n' ;;
esac
EOF
cat > "$SIM/bin/curl" <<EOF
#!/bin/bash
echo "curl \$*" >> "$SIM/descargas.txt"
[ -n "\${SIM_SIN_RED:-}" ] && exit 6
salida=""; prev=""; for a in "\$@"; do [ "\$prev" = "-o" ] && salida="\$a"; prev="\$a"; done
cp "$SIM/paquete-actual.tgz" "\$salida"
EOF
cat > "$SIM/bin/uname" <<'EOF'
#!/bin/bash
[ "${1:-}" = "-m" ] && { echo "${SIM_UNAME:-arm64}"; exit 0; }
/bin/uname "$@"
EOF
cat > "$SIM/bin/xcode-select" <<'EOF'
#!/bin/bash
[ -n "${SIM_SIN_HERRAMIENTAS:-}" ] && { echo "xcode-select: error: unable to get active developer directory" >&2; exit 2; }
echo "/Library/Developer/CommandLineTools"
EOF
printf '#!/bin/bash\necho 26.5.2\n' > "$SIM/bin/sw_vers"
for c in install_name_tool codesign; do
  printf '#!/bin/bash\necho "%s $*" >> "%s/llamadas.txt"\n[ "%s" = codesign ] && [ -n "${SIM_FALLO_FIRMA:-}" ] && exit 1\nexit 0\n' "$c" "$SIM" "$c" > "$SIM/bin/$c"
done
printf '#!/bin/bash\nexit 0\n' > "$SIM/bin/xattr"
# open: Device Hub (Xcode 27) entiende su enlace devices:// y su identificador; con SIM_SIN_VISOR no hay ni Device Hub ni Simulator
cat > "$SIM/bin/open" <<EOF
#!/bin/bash
echo "open \$*" >> "$SIM/llamadas.txt"
if [ -n "\${SIM_SIN_VISOR:-}" ]; then
  case "\$*" in devices://*|"-b com.apple.dt.Devices"*|*Simulator*) exit 1 ;; esac
fi
exit 0
EOF
chmod +x "$SIM/bin/"*

# Los temas: seis PDF compilados (X.Y.N/X.Y.N.pdf, de tamaños distintos) y uno que no es el del tema
T="$SIM/TCEE/temario"
n=0
for tema in Ejercicio-3/Parte-A/3.A.1 Ejercicio-3/Parte-A/3.A.2 Ejercicio-3/Parte-B/3.B.7 Ejercicio-3/Parte-B/3.B.15 \
            Ejercicio-4/Parte-A/4.A.3 Ejercicio-4/Parte-B/4.B.9; do
  n=$((n + 1)); mkdir -p "$T/$tema"
  head -c $((n * 1000)) /dev/zero | tr '\0' 'x' > "$T/$tema/$(basename "$tema").pdf"
done
echo "no es del tema" > "$T/Ejercicio-3/Parte-A/3.A.1/apuntes.pdf"
ESPERADOS="3.A.1.pdf 3.A.2.pdf 3.B.15.pdf 4.B.9.pdf"     # por tamaño, con seis: el 1.º, el 2.º, el 4.º y el 6.º

MALOS=0
TOTAL=0
# caso NOMBRE SALIDA(0|1) PDFIUM(con|sin|-) PAQUETE(marco|dylib) PREPARAR(sacado|paquete|nada|malo) APARATOS(normal|arrancado|
#      sin-ipad|vacio) UDID_ESPERADO [VAR=valor…]
caso() {
  local nombre="$1" esperada="$2" pdfium="$3" paquete="$4" preparar="$5" aparatos="$6" udid="$7"; shift 7
  TOTAL=$((TOTAL + 1))
  rm -rf "$SIM/home" "$E" "$SIM/llamadas.txt" "$SIM/descargas.txt" "$SIM/mapa.txt" "$SIM/mapa-mupdf.txt" "$SIM/TCEE/main/app/.ipad.log"
  mkdir -p "$SIM/home/Applications/TCEE.app" "$DIRPDF" "$E"; echo anterior > "$SIM/home/Applications/TCEE.app/marca"
  poner_conf "$paquete"
  cp "$MAIN/app/mac/pdfium.conf" "$SIM/TCEE/main/app/mac/pdfium.conf"
  case "$aparatos" in
    normal) cp "$SIM/aparatos.json" "$E/aparatos.json" ;;
    *) cp "$SIM/aparatos-$aparatos.json" "$E/aparatos.json" ;;
  esac
  [ "$aparatos" = "arrancado" ] && : > "$E/arrancado-UDID-AIR11"
  cp "$SIM/sistemas.json" "$E/sistemas.json"
  local v dos="" sin_temas="" previo="" fijada="" tocada="" marcas="" mupdf="con"
  for v in "$@"; do
    case "$v" in
      SIM_MUPDF=no|SIM_FALLO_CON_MUPDF=1|SIM_UNAME=x86_64|SIM_FALLO_CON_PDFIUM=1) mupdf="sin" ;;
      SIM_MARCAS_EN_APP=1) marcas=1; dos=1 ;;
      SIM_SIN_IOS=1) cp "$SIM/sistemas-vacio.json" "$E/sistemas.json" ;;
      SIM_XCODE_EN_APLICACIONES=1) mkdir -p "$SIM/home/Applications/Xcode.app/Contents/Developer" ;;
      SIM_XCODE26=1) mkdir -p "$SIM/home/Applications/Xcode.app/Contents/Developer/Applications/Simulator.app" ;;
      SIM_SUMA_FIJADA=*)   # la suma de la biblioteca, fijada en pdfium.conf (desde la 0.58.1): la de verdad del paquete falso, u otra
        fijada="${v#SIM_SUMA_FIJADA=}"
        local b="$SIM/p-marco/lib/pdfium.framework/pdfium" suma
        [ "$paquete" = "dylib" ] && b="$SIM/p-dylib/lib/libpdfium.dylib"
        suma="$(sha256sum "$b" | cut -d' ' -f1)"
        [ "$fijada" = "mala" ] && suma="$(printf '%064d' 0)"
        sed -i "s|^PDFIUM_SHA256_BIBLIOTECA_SIMULADOR=.*|PDFIUM_SHA256_BIBLIOTECA_SIMULADOR=\"$suma\"|" "$CONF" ;;
      SIM_BIBLIOTECA_TOCADA=1) tocada=1 ;;
      SIM_DOS_VECES=1) dos=1 ;;
      SIM_SIN_TEMAS=1) sin_temas=1 ;;
      SIM_PREVIO=*) previo="${v#SIM_PREVIO=}" ;;
      SIM_OTRA_VERSION=1) sed -i 's|^PDFIUM_VERSION=.*|PDFIUM_VERSION="chromium/9999"|' "$SIM/TCEE/main/app/mac/pdfium.conf" ;;
    esac
  done
  [ -n "$previo" ] && { mkdir -p "$SIM/home/.tcee/ipad"; echo "$previo" > "$SIM/home/.tcee/ipad/simulador"; }
  [ -n "$sin_temas" ] && mv "$T" "$T.aparte"
  case "$preparar" in
    sacado) tar -xzf "$SIM/paquete-$paquete.tgz" -C "$DIRPDF"     # como lo deja el guion: con la suma de la biblioteca
            if [ "$paquete" = "marco" ]; then sha256sum "$DIRPDF/lib/pdfium.framework/pdfium" | cut -d' ' -f1 > "$DIRPDF/biblioteca.sha256"
            else sha256sum "$DIRPDF/lib/libpdfium.dylib" | cut -d' ' -f1 > "$DIRPDF/biblioteca.sha256"; fi ;;
    paquete) cp "$SIM/paquete-$paquete.tgz" "$DIRPDF/$PDFIUM_PAQUETE_SIMULADOR" ;;
    malo) cp "$SIM/paquete-malo.tgz" "$DIRPDF/$PDFIUM_PAQUETE_SIMULADOR" ;;
  esac
  if [ -n "$tocada" ]; then     # el paquete, guardado, y la biblioteca sacada, cambiada después
    cp "$SIM/paquete-$paquete.tgz" "$DIRPDF/$PDFIUM_PAQUETE_SIMULADOR"
    echo "biblioteca cambiada" > "$DIRPDF/lib/pdfium.framework/pdfium"
  fi
  local veces=1; [ -n "$dos" ] && veces=2
  local codigo=0 vez
  local fuente2="$T/Ejercicio-3/Parte-A/3.A.2/3.A.2.pdf"
  for vez in $(seq 1 $veces); do
    [ "$vez" = 2 ] && rm -f "$SIM/llamadas.txt" "$SIM/descargas.txt"
    if [ "$vez" = 2 ] && [ -n "$marcas" ]; then
      echo " marcas" >> "$E/datos-$udid/Documents/3.A.1.pdf"      # la app guardó marcas en él
      cp "$fuente2" "$SIM/3.A.2.antes"
      echo " compilado otra vez" >> "$fuente2"                     # el tema, compilado otra vez
    fi
    env -i PATH="$SIM/bin:/usr/bin:/bin" HOME="$SIM/home" TMPDIR="$SIM" TCEE_IPAD_ESPERA=0 "$@" \
      bash "$SIM/TCEE/main/scripts/instalar_ipad.sh" > "$SIM/salida.txt" 2>&1
    codigo=$?
  done
  [ -n "$sin_temas" ] && mv "$T.aparte" "$T"
  local motivo="" A="$E/instalada-$udid/TCEE.app" llamada
  if [ -n "$marcas" ]; then
    grep -q " marcas" "$E/datos-$udid/Documents/3.A.1.pdf" || motivo="$motivo pisó el PDF con marcas guardadas en la app;"
    cmp -s "$fuente2" "$E/datos-$udid/Documents/3.A.2.pdf" || motivo="$motivo no puso al día el PDF del tema compilado otra vez;"
    mv -f "$SIM/3.A.2.antes" "$fuente2"
  fi
  [ "$codigo" = "$esperada" ] || motivo="$motivo salida $codigo (esperada $esperada);"
  [ -f "$SIM/home/Applications/TCEE.app/marca" ] || motivo="$motivo tocó la app del Mac;"
  [ -f "$SIM/TCEE/main/app/.ipad.log" ] && grep -q "^Probar la app TCEE en el simulador de iPad" "$SIM/TCEE/main/app/.ipad.log" \
    || motivo="$motivo no dejó el registro en app/.ipad.log;"
  grep -qE "simctl (erase|delete|uninstall)" "$SIM/llamadas.txt" 2>/dev/null && motivo="$motivo borró algo del simulador;"
  llamada="$(grep "^swiftc " "$SIM/llamadas.txt" 2>/dev/null | tail -1)"
  if [ -n "$llamada" ]; then
    local objetivo="arm64-apple-ios17.0-simulator" f
    case " $* " in *" SIM_UNAME=x86_64 "*) objetivo="x86_64-apple-ios17.0-simulator" ;; esac
    for f in "-target $objetivo" "-sdk $SIM/sdk/iPhoneSimulator.sdk" "-swift-version 5" "-parse-as-library" "-module-name TCEE"; do
      printf '%s' "$llamada" | grep -q -- "$f" || motivo="$motivo swiftc sin «${f}»;"
    done
    for f in $NUCLEO; do
      printf '%s' "$llamada" | grep -q "app/mac/Visor/$f.swift" || motivo="$motivo swiftc sin Visor/$f.swift;"
    done
    for f in "$MAIN"/app/ipad/*.swift; do
      printf '%s' "$llamada" | grep -q "app/ipad/$(basename "$f")" || motivo="$motivo swiftc sin app/ipad/$(basename "$f");"
    done
    printf '%s' "$llamada" | grep -qE "MesaLectura|LienzoCapas|/Lectura\.swift|/TCEE\.swift|/Pruebas/" && motivo="$motivo swiftc con piezas del Mac;"
  fi
  if [ "$esperada" = 0 ]; then
    [ -f "$A/TCEE" ] || motivo="$motivo no instaló la app en $udid;"
    [ "$(cat "$SIM/home/.tcee/ipad/simulador" 2>/dev/null)" = "$udid" ] || motivo="$motivo no apuntó el simulador elegido;"
    grep -q "^lanzar $udid es.oposiciontcee.ipad MallocSpaceEfficient=1$" "$SIM/llamadas.txt" 2>/dev/null \
      || motivo="$motivo no la abrió (o sin MallocSpaceEfficient=1);"
    grep -q "simctl launch --stdout=$SIM/home/.tcee/ipad-salida.log --stderr=$SIM/home/.tcee/ipad-salida.log" "$SIM/llamadas.txt" \
      || motivo="$motivo no recoge lo que dice al abrirse;"
    grep -q "^codesign --force --sign - --timestamp=none .*/TCEE.app$" "$SIM/llamadas.txt" || motivo="$motivo no firmó la app;"
    [ -f "$A/PkgInfo" ] || motivo="$motivo sin PkgInfo;"
    local plist
    plist="$(python3 - "$A/Info.plist" "$VERSION" <<'PY' 2>&1
import plistlib, sys
d = plistlib.load(open(sys.argv[1], 'rb'))
assert open(sys.argv[1], 'rb').read(6) == b'bplist', 'no está en binario'
esperado = {'CFBundleIdentifier': 'es.oposiciontcee.ipad', 'CFBundleExecutable': 'TCEE', 'CFBundleShortVersionString': sys.argv[2],
            'MinimumOSVersion': '17.0', 'CFBundleSupportedPlatforms': ['iPhoneSimulator'], 'DTSDKName': 'iphonesimulator27.3',
            'DTPlatformName': 'iphonesimulator', 'UIDeviceFamily': [2]}
for k, v in esperado.items():
    assert d.get(k) == v, f'{k} = {d.get(k)!r}'
e = d['UIApplicationSceneManifest']['UISceneConfigurations']['UIWindowSceneSessionRoleApplication'][0]
assert e['UISceneDelegateClassName'] == 'EscenaTCEE', 'escena'
assert 'UILaunchScreen' in d, 'sin UILaunchScreen'
print(d['TCEEPDFium'])
PY
)"
    case "$plist" in *Error*|*assert*) motivo="$motivo Info.plist: $(printf '%s' "$plist" | tail -1);" ;; esac
    if [ "$pdfium" = "con" ]; then
      [ "$plist" = "$PDFIUM_VERSION_LARGA ($PDFIUM_VERSION)" ] || motivo="$motivo Info.plist no dice la versión de PDFium ($plist);"
      if [ "$paquete" = "marco" ]; then
        printf '%s' "$llamada" | grep -q -- "-I .*/CPDFium .*-Xlinker .*/Frameworks/pdfium.framework/pdfium -Xlinker -rpath -Xlinker @executable_path/Frameworks" \
          || motivo="$motivo no enlazó el marco de PDFium con su rpath;"
        [ -f "$A/Frameworks/pdfium.framework/pdfium" ] || motivo="$motivo la app no lleva pdfium.framework;"
        grep -q "^codesign --force --sign - --timestamp=none .*/Frameworks/pdfium.framework$" "$SIM/llamadas.txt" \
          || motivo="$motivo no firmó el marco de PDFium;"
      else
        printf '%s' "$llamada" | grep -q -- "-I .*/CPDFium .*-Xlinker .*/Frameworks/libpdfium.dylib -Xlinker -rpath -Xlinker @executable_path/Frameworks" \
          || motivo="$motivo no enlazó libpdfium.dylib con su rpath;"
        [ -f "$A/Frameworks/libpdfium.dylib" ] || motivo="$motivo la app no lleva libpdfium.dylib;"
      fi
      [ -f "$A/PDFium/LICENSE" ] && [ -f "$A/PDFium/licenses/pdfium.txt" ] || motivo="$motivo la app no lleva las licencias de PDFium;"
      for f in fpdfview.h fpdf_edit.h fpdf_text.h fpdf_doc.h fpdf_annot.h; do
        grep -q "header \"$f\"" "$SIM/mapa.txt" 2>/dev/null || motivo="$motivo el mapa de módulo no lleva $f;"
      done
      grep -q "link" "$SIM/mapa.txt" 2>/dev/null && motivo="$motivo el mapa de módulo enlaza (la biblioteca va por su ruta);"
      [ -s "$DIRPDF/biblioteca.sha256" ] || [ -n "$fijada" ] || motivo="$motivo no apuntó la suma de la biblioteca;"
      [ -n "$fijada" ] && grep -q "Queda apuntada" "$SIM/salida.txt" && motivo="$motivo apuntó otra suma con la suya fijada;"
    fi
    # 0.60: MuPDF, dentro (estático, con el módulo de app/mac/MuPDF y su licencia) o, si no, el aviso
    if [ "$mupdf" = "con" ]; then
      local dm="$SIM/home/.tcee/mupdf-ios/$MUPDF_VERSION_IPAD/simulador"
      for f in "-I $SIM/TCEE/main/app/mac/MuPDF" "-Xlinker $dm/guardar.o" "-Xlinker $dm/libmupdf.a" "-Xlinker $dm/libmupdf-third.a" "-lc++"; do
        printf '%s' "$llamada" | grep -qF -- "$f" || motivo="$motivo swiftc sin «${f}»;"
      done
      grep -q "module CMuPDFGuardar" "$SIM/mapa-mupdf.txt" 2>/dev/null || motivo="$motivo sin el módulo CMuPDFGuardar;"
      [ -f "$A/MuPDF/COPYING" ] || motivo="$motivo la app no lleva la licencia de MuPDF;"
      grep -qF "MuPDF $MUPDF_VERSION_IPAD, dentro de la app" "$SIM/salida.txt" || motivo="$motivo no dice que lleva MuPDF;"
      grep -q "^instalar_mupdf_ios 17.0$" "$SIM/llamadas.txt" || motivo="$motivo no preparó MuPDF para iPadOS 17.0;"
    else
      printf '%s' "$llamada" | grep -q "guardar.o" && motivo="$motivo se enlazó con MuPDF;"
      [ -e "$A/MuPDF" ] && motivo="$motivo la app lleva MuPDF;"
      grep -q "Aviso: la app se fabrica sin MuPDF" "$SIM/salida.txt" || motivo="$motivo no avisa de que va sin MuPDF;"
    fi
    if [ "$pdfium" = "sin" ]; then
      printf '%s' "$llamada" | grep -q "CPDFium" && motivo="$motivo se enlazó con PDFium;"
      [ -e "$A/Frameworks" ] && motivo="$motivo la app lleva PDFium;"
      case "$plist" in "no: "*) ;; *) motivo="$motivo Info.plist no dice por qué no hay PDFium ($plist);" ;; esac
      grep -q "Aviso: la app se fabrica sin PDFium" "$SIM/salida.txt" || motivo="$motivo no avisa de que va sin PDFium;"
    fi
    # los PDF de los temas: los cuatro de siempre (o ninguno), nunca uno que no sea el del tema
    local docs="$E/datos-$udid/Documents" hay
    hay="$(ls "$docs" 2>/dev/null | sort | tr '\n' ' ' | sed 's/ $//')"
    if [ -n "$sin_temas" ]; then
      [ -z "$hay" ] || motivo="$motivo copió PDF sin temas ($hay);"
      grep -q "no he encontrado PDF compilados de temas" "$SIM/salida.txt" || motivo="$motivo no avisa de que no hay temas;"
    else
      [ "$hay" = "$ESPERADOS" ] || motivo="$motivo PDF copiados: «${hay}» (esperados «${ESPERADOS}»);"
    fi
  fi
  # lo de cada caso
  for v in "$@"; do
    case "$v" in
      SIM_ESPERA_TEXTO=*) grep -qF "${v#SIM_ESPERA_TEXTO=}" "$SIM/salida.txt" || motivo="$motivo no dice «${v#SIM_ESPERA_TEXTO=}»;" ;;
      SIM_ESPERA_LLAMADA=*) grep -qF "${v#SIM_ESPERA_LLAMADA=}" "$SIM/llamadas.txt" 2>/dev/null || motivo="$motivo sin la llamada «${v#SIM_ESPERA_LLAMADA=}»;" ;;
      SIM_SIN_LLAMADA=*) grep -qF "${v#SIM_SIN_LLAMADA=}" "$SIM/llamadas.txt" 2>/dev/null && motivo="$motivo con la llamada «${v#SIM_SIN_LLAMADA=}»;" ;;
      SIM_SIN_TEXTO=*) grep -qF "${v#SIM_SIN_TEXTO=}" "$SIM/salida.txt" && motivo="$motivo dice «${v#SIM_SIN_TEXTO=}»;" ;;
    esac
  done
  if [ -n "$dos" ]; then
    [ -f "$SIM/descargas.txt" ] && motivo="$motivo la segunda vez volvió a descargar;"
  else
    case "$preparar" in
      nada) grep -q "$PDFIUM_URL_BASE/$PDFIUM_PAQUETE_SIMULADOR" "$SIM/descargas.txt" 2>/dev/null || motivo="$motivo no descargó el paquete;" ;;
      sacado) [ -f "$SIM/descargas.txt" ] && motivo="$motivo descargó sin hacer falta;" ;;
    esac
  fi
  if [ -z "$motivo" ]; then echo "✔ $nombre"; else echo "✘ $nombre:$motivo"; sed 's/^/    /' "$SIM/salida.txt" | tail -14; MALOS=$((MALOS + 1)); fi
}

caso "todo bien (PDFium ya sacado, con su marco)" 0 con marco sacado normal UDID-PRO13 \
  "SIM_ESPERA_TEXTO=Simulador: iPad Pro 13-inch (M5), iPadOS 27.3" "SIM_ESPERA_LLAMADA=simctl boot UDID-PRO13" \
  "SIM_ESPERA_TEXTO=✅ La app TCEE" "SIM_ESPERA_TEXTO=copiados ahora" \
  "SIM_ESPERA_TEXTO=Qué probar (main/APP.md §21, «0.61»" "SIM_ESPERA_TEXTO=2. Deshacer: las flechas"
caso "Xcode 27, sin la app Simulator: el iPad, a la vista en Device Hub" 0 con marco sacado normal UDID-PRO13 \
  "SIM_ESPERA_LLAMADA=open devices://device/open?id=UDID-PRO13" "SIM_ESPERA_TEXTO=a la vista en Device Hub" \
  "SIM_SIN_LLAMADA=Simulator.app"
caso "Xcode 26: la app Simulator de ese Xcode, no Device Hub" 0 con marco sacado normal UDID-PRO13 SIM_SIN_SDK=1 \
  SIM_XCODE_EN_APLICACIONES=1 SIM_XCODE26=1 "SIM_ESPERA_TEXTO=a la vista en la app Simulator" "SIM_SIN_LLAMADA=devices://" \
  "SIM_ESPERA_LLAMADA=Xcode.app/Contents/Developer/Applications/Simulator.app --args -CurrentDeviceUDID UDID-PRO13"
caso "ni Device Hub ni Simulator: dice cómo verlo y la abre igual" 0 con marco sacado normal UDID-PRO13 SIM_SIN_VISOR=1 \
  "SIM_ESPERA_TEXTO=Xcode › Open Developer" "SIM_ESPERA_TEXTO=Tool › Device Hub" "SIM_SIN_TEXTO=a la vista en"
caso "la suma de la biblioteca, fijada: la comprueba y no apunta otra" 0 con marco sacado normal UDID-PRO13 \
  SIM_SUMA_FIJADA=buena "SIM_SIN_TEXTO=la saco otra vez"
caso "solo el paquete y la suma fijada: lo saca y la cumple" 0 con marco paquete normal UDID-PRO13 SIM_SUMA_FIJADA=buena
caso "biblioteca cambiada: la saca otra vez del paquete, sin descargar" 0 con marco sacado normal UDID-PRO13 \
  SIM_SUMA_FIJADA=buena SIM_BIBLIOTECA_TOCADA=1 "SIM_ESPERA_TEXTO=no cumple su suma; la saco otra vez del paquete"
caso "la biblioteca del paquete no cumple la suma fijada: sin PDFium" 0 sin marco paquete normal UDID-PRO13 \
  SIM_SUMA_FIJADA=mala "SIM_ESPERA_TEXTO=no coincide con su suma"
caso "solo el paquete: lo saca y apunta la suma de la biblioteca" 0 con marco paquete normal UDID-PRO13 \
  "SIM_ESPERA_TEXTO=Queda apuntada en"
caso "sin PDFium en el Mac: lo descarga (con su nombre, tamaño y suma)" 0 con marco nada normal UDID-PRO13 \
  "SIM_ESPERA_TEXTO=Descargando PDFium para el simulador ($PDFIUM_PAQUETE_SIMULADOR"
caso "paquete con la suma mal y sin red: sin PDFium" 0 sin marco malo normal UDID-PRO13 SIM_SIN_RED=1
caso "paquete con libpdfium.dylib en vez del marco" 0 con dylib sacado normal UDID-PRO13
caso "otro nombre de instalación: se arregla en la copia" 0 con dylib sacado normal UDID-PRO13 SIM_OTRO_ID=1 \
  "SIM_ESPERA_LLAMADA=install_name_tool -id @rpath/libpdfium.dylib"
caso "con PDFium no compila: sin PDFium" 0 sin marco sacado normal UDID-PRO13 SIM_FALLO_CON_PDFIUM=1 \
  "SIM_ESPERA_TEXTO=Pruebo sin PDFium"
caso "no compila: no toca el simulador" 1 - marco sacado normal - SIM_FALLO_SWIFT=1 "SIM_SIN_LLAMADA=simctl install" \
  "SIM_ESPERA_TEXTO=No se pudo fabricar la app del iPad"
caso "Mac sin chip de Apple: para el simulador x86_64 y sin PDFium" 0 sin marco sacado normal UDID-PRO13 SIM_UNAME=x86_64
caso "Xcode sin elegir en xcode-select: usa el de Aplicaciones" 0 con marco sacado normal UDID-PRO13 SIM_SIN_SDK=1 \
  SIM_XCODE_EN_APLICACIONES=1 "SIM_ESPERA_TEXTO=Uso el Xcode de"
caso "sin Xcode: lo dice" 1 - marco sacado normal - SIM_SIN_SDK=1 "SIM_ESPERA_TEXTO=No encuentro Xcode" \
  "SIM_SIN_LLAMADA=swiftc"
caso "sin herramientas de Apple y sin Xcode: lo dice" 1 - marco sacado normal - SIM_SIN_HERRAMIENTAS=1 SIM_SIN_SDK=1 \
  "SIM_ESPERA_TEXTO=No encuentro Xcode" "SIM_SIN_LLAMADA=swiftc"
caso "licencia de Xcode sin aceptar: lo dice" 1 - marco sacado normal - SIM_LICENCIA=1 "SIM_ESPERA_TEXTO=licencia de Xcode"
caso "sin ningún iPad: crea uno con el iPadOS más nuevo" 0 con marco sacado sin-ipad UDID-NUEVO \
  "SIM_ESPERA_LLAMADA=simctl create iPad para TCEE com.apple.CoreSimulator.SimDeviceType.iPad-Pro-13-inch-M5-12GB com.apple.CoreSimulator.SimRuntime.iOS-27-3"
caso "sin ningún simulador de iOS: lo dice" 1 - marco sacado vacio - SIM_SIN_IOS=1 \
  "SIM_ESPERA_TEXTO=no hay ningún simulador de iPad ni de iOS" "SIM_SIN_LLAMADA=simctl install"
caso "simctl no contesta: lo dice" 1 - marco sacado normal - SIM_SIMCTL_ROTO=1 "SIM_ESPERA_TEXTO=No puedo hablar con el simulador"
caso "un iPad ya arrancado: ese, sin arrancarlo otra vez" 0 con marco sacado arrancado UDID-AIR11 "SIM_SIN_LLAMADA=simctl boot UDID" \
  "SIM_ESPERA_TEXTO=(ya arrancado)"
caso "el iPad de la otra vez, aunque haya otro mejor" 0 con marco sacado normal UDID-VIEJO SIM_PREVIO=UDID-VIEJO \
  "SIM_ESPERA_TEXTO=Simulador: iPad Pro 13-inch (M4), iPadOS 26.2"
caso "el de la otra vez ya no existe: el mejor" 0 con marco sacado normal UDID-PRO13 SIM_PREVIO=UDID-BORRADO
caso "el simulador no acepta la app: lo dice" 1 - marco sacado normal - SIM_FALLO_INSTALAR=1 \
  "SIM_ESPERA_TEXTO=El simulador no ha aceptado la app" "SIM_SIN_LLAMADA=simctl launch"
caso "la app se cae al abrirse: enseña lo que dijo y el informe" 1 - marco sacado normal - SIM_SE_CAE=1 \
  "SIM_ESPERA_TEXTO=Library not loaded: @rpath/pdfium.framework/pdfium" "SIM_ESPERA_TEXTO=Informe del fallo" \
  "SIM_ESPERA_TEXTO=\"termination\"" "SIM_ESPERA_TEXTO=se cierra al abrirse"
caso "segunda vez: los PDF ya estaban y no descarga nada" 0 con marco nada normal UDID-PRO13 SIM_DOS_VECES=1 \
  "SIM_ESPERA_TEXTO=0 copiados ahora, 4 que ya" "SIM_SIN_LLAMADA=install_name_tool"
caso "PDF con marcas guardadas en la app: no se pisan; el tema compilado otra vez, sí" 0 con marco sacado normal UDID-PRO13 \
  SIM_MARCAS_EN_APP=1 "SIM_ESPERA_TEXTO=1 copiados ahora, 2 que ya" "SIM_ESPERA_TEXTO=y 1 con marcas guardadas en la app"
caso "sin MuPDF: avisa y la fabrica sin guardar las marcas" 0 con marco sacado normal UDID-PRO13 SIM_MUPDF=no \
  "SIM_ESPERA_TEXTO=Aviso: la app se fabrica sin MuPDF (simulado: no se pudo)"
caso "con MuPDF no compila: sin MuPDF y con PDFium" 0 con marco sacado normal UDID-PRO13 SIM_FALLO_CON_MUPDF=1 \
  "SIM_ESPERA_TEXTO=Pruebo sin MuPDF" "SIM_SIN_TEXTO=Pruebo sin PDFium"
caso "sin PDF de temas: avisa y abre igual" 0 con marco sacado normal UDID-PRO13 SIM_SIN_TEMAS=1
caso "el PDFium del Mac es otra versión: avisa" 0 con marco sacado normal UDID-PRO13 SIM_OTRA_VERSION=1 \
  "SIM_ESPERA_TEXTO=Aviso: el PDFium del iPad"
caso "no se puede firmar PDFium: sin él (y la app tampoco se firma)" 1 - marco sacado normal - SIM_FALLO_FIRMA=1 \
  "SIM_ESPERA_TEXTO=No se pudo firmar la app"

# lo fijo del repositorio: la misma versión de PDFium que el Mac, y el paquete del simulador para arm64
TOTAL=$((TOTAL + 1))
VERSION_MAC="$(. "$MAIN/app/mac/pdfium.conf"; echo "$PDFIUM_VERSION $PDFIUM_URL_BASE")"
VERSION_IPAD="$(. "$MAIN/app/ipad/pdfium.conf"; echo "$PDFIUM_VERSION $PDFIUM_URL_BASE")"
if [ "$VERSION_MAC" = "$VERSION_IPAD" ] && grep -q '^PDFIUM_PAQUETE_SIMULADOR="pdfium-ios-simulator-arm64.tgz"$' "$MAIN/app/ipad/pdfium.conf" \
   && grep -qE '^PDFIUM_SHA256_SIMULADOR="[0-9a-f]{64}"$' "$MAIN/app/ipad/pdfium.conf" \
   && grep -qE '^PDFIUM_SHA256_BIBLIOTECA_SIMULADOR="[0-9a-f]{64}"$' "$MAIN/app/ipad/pdfium.conf"; then
  echo "✔ app/ipad/pdfium.conf: la versión y la dirección del Mac, y el paquete del simulador arm64 con su suma y la de su biblioteca"
else
  echo "✘ app/ipad/pdfium.conf: no es la versión del Mac ($VERSION_IPAD frente a $VERSION_MAC) o le falta el paquete, su suma o la de su biblioteca"
  MALOS=$((MALOS + 1))
fi
[ $MALOS = 0 ] && echo "Simulador del iPad: $TOTAL de $TOTAL" || echo "Simulador del iPad: $MALOS de $TOTAL casos fallan"
exit $MALOS
