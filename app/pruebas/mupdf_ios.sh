#!/bin/bash
# Prueba de scripts/instalar_mupdf_ios.sh (0.60, F6; main/VISOR.md §10b y §13) sin Mac (en la nube): un Mac simulado con sus
# órdenes de mentira (xcrun, el clang del Mac y el del simulador, make, curl, uname y el Python de la Mesa) y unas fuentes de
# MuPDF falsas con la forma de las de verdad (mupdf-1.26.10-source/, con su Makefile, su version.h y su COPYING). Cada caso
# mira lo que dice la última línea («MuPDF del iPad: sí (…)» o «no (motivo)»), qué se descarga y de dónde (con su tamaño y su
# suma), qué se fabrica (make generate y las dos bibliotecas, para este Mac y para el simulador, con las opciones de
# app/ipad/mupdf.conf, el objetivo arm64-apple-ios17.0-simulator y sin los objetos sueltos después), la herramienta de prueba
# (con las bibliotecas del Mac y -lc++) y sus dos pruebas (guardar_dos_caminos.py --sin-dibujo y prueba_mesa_guardar.py),
# la aprobación (solo si las dos aciertan) y lo que deja para la app (guardar.o para el simulador, las dos bibliotecas y la
# licencia). Nunca hace fallar la tarea: sale siempre con 0. No compila nada de verdad: eso solo se ve en el Mac (VISOR.md §11).
# Desde la 0.61, también para el iPad de verdad (segundo argumento «dispositivo»: build/dev-arm64, el objetivo
# arm64-apple-ios17.0 con el SDK iphoneos, aprobado-dispositivo y dispositivo/), sin rehacer las del Mac si las dejó al día el
# simulador, y sin tocar lo del simulador (ni lo del iPad al fabricar para el simulador).
# Uso: bash app/pruebas/mupdf_ios.sh   (sale con 0 si todo está bien)
set -u
MAIN="$(cd "$(dirname "$0")/../.." && pwd)"
SIM="$(mktemp -d "${TMPDIR:-/tmp}/sim-mupdf-ios.XXXXXX")"
trap 'rm -rf "$SIM"' EXIT
M="$SIM/TCEE/main"
mkdir -p "$SIM/bin" "$SIM/home/.tcee/mesa/bin" "$M/scripts/visor" "$M/app/mac" "$M/app/ipad" "$SIM/sdk/iPhoneSimulator.sdk" \
  "$SIM/sdk/MacOSX.sdk" "$SIM/sdk/iPhoneOS.sdk"
cp "$MAIN/scripts/instalar_mupdf_ios.sh" "$M/scripts/"
cp -r "$MAIN/app/mac/MuPDF" "$M/app/mac/MuPDF"
cp "$MAIN/app/mac/mupdf.conf" "$M/app/mac/"
cp "$MAIN/app/ipad/mupdf.conf" "$SIM/mupdf.conf.original"
touch "$M/scripts/visor/guardar_dos_caminos.py" "$M/scripts/prueba_mesa_guardar.py"
. "$SIM/mupdf.conf.original"
VERSION="$MUPDF_VERSION"

# Las fuentes falsas: como las de verdad, en una carpeta mupdf-<versión>-source; y otras de otra versión
fuentes() {   # fuentes CARPETA VERSION PAQUETE
  local d="$1/mupdf-$2-source"
  mkdir -p "$d/include/mupdf/fitz" "$d/source"
  printf '# GNU Makefile (falso)\n' > "$d/Makefile"
  printf '#define FZ_VERSION "%s"\n' "$2" > "$d/include/mupdf/fitz/version.h"
  echo "AGPL falsa" > "$d/COPYING"
  (cd "$1" && tar -czf "$3" "mupdf-$2-source")
}
fuentes "$SIM/f-buenas" "$VERSION" "$SIM/fuentes-buenas.tgz"
fuentes "$SIM/f-otras" "9.9.9" "$SIM/fuentes-otras.tgz"
echo "esto no es el paquete" > "$SIM/fuentes-malas.tgz"
CONF="$SIM/mupdf.conf"
poner_conf() {      # el mupdf.conf del iPad con el tamaño y la suma de un paquete falso (o los de otro, con «otro»)
  local p="$SIM/fuentes-$1.tgz" suma bytes
  suma="$(sha256sum "$p" | cut -d' ' -f1)"
  bytes="$(wc -c < "$p" | tr -d ' ')"
  [ "${2:-}" = "suma-mala" ] && suma="$(printf '%064d' 0)"
  [ "${2:-}" = "tamano-malo" ] && bytes=$((bytes + 1))
  sed -e "s|^MUPDF_FUENTE_SHA256=.*|MUPDF_FUENTE_SHA256=\"$suma\"|" -e "s|^MUPDF_FUENTE_BYTES=.*|MUPDF_FUENTE_BYTES=$bytes|" \
      "$SIM/mupdf.conf.original" > "$CONF"
  cp "$p" "$SIM/paquete-actual.tgz"
}

# Las órdenes de mentira
cat > "$SIM/bin/xcrun" <<FALSO
#!/bin/bash
echo "xcrun \$*" >> "$SIM/llamadas.txt"
sdk=""
[ "\$1" = "--sdk" ] && { sdk="\$2"; shift 2; }
case "\$1" in
  --show-sdk-path)
    case "\$sdk" in
      iphonesimulator) echo "$SIM/sdk/iPhoneSimulator.sdk" ;;
      iphoneos) echo "$SIM/sdk/iPhoneOS.sdk" ;;
      *) echo "$SIM/sdk/MacOSX.sdk" ;;
    esac ;;
  --show-sdk-version) echo "27.3" ;;
  --find)
    [ -n "\${SIM_SIN_XCODE:-}" ] && [ "\$sdk" = "iphonesimulator" ] && exit 1
    [ -n "\${SIM_SIN_IPHONEOS:-}" ] && [ "\$sdk" = "iphoneos" ] && exit 1
    fin="mac"; [ "\$sdk" = "iphonesimulator" ] && fin="sim"; [ "\$sdk" = "iphoneos" ] && fin="dev"
    case "\$2" in
      clang|clang++) echo "$SIM/bin/\$2-\$fin" ;;
      ar|ranlib) [ "\$fin" = "dev" ] && echo "$SIM/bin/\$2-dev" || echo "$SIM/bin/\$2-sim" ;;
    esac ;;
esac
exit 0
FALSO
# clang: con -c, el objeto; si no, la herramienta de prueba (un guion que dice su versión)
for c in clang-sim clang-mac clang-dev; do
cat > "$SIM/bin/$c" <<FALSO
#!/bin/bash
[ "\$1" = "--version" ] && { echo "Apple clang version 27.0.0 (simulado)"; exit 0; }
echo "$c \$*" >> "$SIM/llamadas.txt"
salida=""; prev=""; objeto=""
for a in "\$@"; do [ "\$prev" = "-o" ] && salida="\$a"; [ "\$a" = "-c" ] && objeto=1; prev="\$a"; done
[ "$c" != clang-mac ] && [ -n "\$objeto" ] && [ -n "\${SIM_GUARDAR_NO_COMPILA:-}" ] && { echo "guardar.c:1:1: error: simulado"; exit 1; }
if [ -n "\$objeto" ]; then echo "objeto falso" > "\$salida"; exit 0; fi
printf '#!/bin/bash\n[ "\$1" = "--version" ] && echo "tcee-guardar con MuPDF %s"\n' "\${SIM_VERSION_HERRAMIENTA:-$VERSION}" > "\$salida"
chmod +x "\$salida"
FALSO
done
for c in clang++-sim clang++-mac clang++-dev ar-sim ranlib-sim ar-dev ranlib-dev; do printf '#!/bin/bash\nexit 0\n' > "$SIM/bin/$c"; done
# make: generate deja una señal; libs, las dos bibliotecas (y unos objetos sueltos) en OUT
cat > "$SIM/bin/make" <<FALSO
#!/bin/bash
echo "make \$* (en \$(basename "\$PWD"))" >> "$SIM/llamadas.txt"
out=""; libs=""; generate=""
for a in "\$@"; do
  case "\$a" in OUT=*) out="\${a#OUT=}" ;; libs) libs=1 ;; generate) generate=1 ;; esac
done
[ -n "\$generate" ] && { [ -n "\${SIM_GENERATE_FALLA:-}" ] && { echo "gperf: no encontrado"; exit 2; }; : > generado.txt; exit 0; }
if [ -n "\$libs" ]; then
  case "\$out" in *"\${SIM_MAKE_FALLA:-ninguna}"*) echo "source/fitz/x.c:1: error: simulado"; exit 2 ;; esac
  mkdir -p "\$out/source/fitz" "\$out/thirdparty"
  echo "objeto" > "\$out/source/fitz/x.o"; echo "deps" > "\$out/source/fitz/x.d"
  echo "biblioteca \$out" > "\$out/libmupdf.a"; echo "terceros \$out" > "\$out/libmupdf-third.a"
fi
exit 0
FALSO
cat > "$SIM/bin/curl" <<FALSO
#!/bin/bash
echo "curl \$*" >> "$SIM/descargas.txt"
[ -n "\${SIM_SIN_RED:-}" ] && exit 6
salida=""; prev=""; for a in "\$@"; do [ "\$prev" = "-o" ] && salida="\$a"; prev="\$a"; done
cp "$SIM/paquete-actual.tgz" "\$salida"
FALSO
cat > "$SIM/bin/uname" <<'FALSO'
#!/bin/bash
[ "${1:-}" = "-m" ] && { echo "${SIM_UNAME:-arm64}"; exit 0; }
/bin/uname "$@"
FALSO
printf '#!/bin/bash\necho 8\n' > "$SIM/bin/sysctl"
# el Python de la Mesa: las dos pruebas de guardar, de mentira
cat > "$SIM/home/.tcee/mesa/bin/python" <<FALSO
#!/bin/bash
echo "python \$*" >> "$SIM/llamadas.txt"
case "\$*" in
  *guardar_dos_caminos.py*)
    if [ -n "\${SIM_DOS_CAMINOS_MAL:-}" ]; then echo "  ✗ resaltado: otro PDF"; echo "Guardar por los dos caminos: 9 de 10 iguales"; exit 1; fi
    echo "Guardar por los dos caminos: 10 de 10 iguales (solo los objetos, sin PDFium, como se pidió)" ;;
  *prueba_mesa_guardar.py*)
    if [ -n "\${SIM_PRUEBA_MAL:-}" ]; then echo "  ✗ el /NM"; echo "Prueba de guardar: 29 de 30"; exit 1; fi
    echo "Prueba de guardar: 30 de 30" ;;
esac
exit 0
FALSO
chmod +x "$SIM/bin/"* "$SIM/home/.tcee/mesa/bin/python"

DIR="$SIM/mupdf-ios"
V="$DIR/$VERSION"
MALOS=0
TOTAL=0
# caso NOMBRE SI(sí|no) PAQUETE(buenas|otras|malas) [VAR=valor…]; con PREVIO=1, sobre lo que dejó el caso anterior; con
# DESTINO=dispositivo (0.61), para el iPad de verdad (si no, sin segundo argumento: el simulador, como siempre)
caso() {
  local nombre="$1" esperado="$2" paquete="$3"; shift 3
  TOTAL=$((TOTAL + 1))
  local v previo="" conf="" destino=""
  for v in "$@"; do
    case "$v" in
      PREVIO=1) previo=1 ;;
      CONF=*) conf="${v#CONF=}" ;;
      DESTINO=*) destino="${v#DESTINO=}" ;;
    esac
  done
  local carpeta="simulador" para="el simulador" objetivo="-target arm64-apple-ios17.0-simulator -isysroot $SIM/sdk/iPhoneSimulator.sdk"
  local clang="clang-sim" build="sim-arm64" aprobado="aprobado"
  if [ "$destino" = "dispositivo" ]; then
    carpeta="dispositivo"; para="el iPad"; objetivo="-target arm64-apple-ios17.0 -isysroot $SIM/sdk/iPhoneOS.sdk"
    clang="clang-dev"; build="dev-arm64"; aprobado="aprobado-dispositivo"
  fi
  [ -n "$previo" ] || rm -rf "$DIR"
  rm -f "$SIM/llamadas.txt" "$SIM/descargas.txt"
  poner_conf "$paquete" "$conf"
  for v in "$@"; do
    case "$v" in
      OPCIONES=*) sed -i "s|^MUPDF_OPCIONES=.*|MUPDF_OPCIONES=\"${v#OPCIONES=}\"|" "$CONF" ;;
      GUARDAR_CAMBIADO=1) echo "/* cambiado */" >> "$M/app/mac/MuPDF/guardar.c" ;;
      SIN_PYTHON=1) mv "$SIM/home/.tcee/mesa/bin/python" "$SIM/python.aparte" ;;
      PREPARAR=paquete) rm -rf "$V/fuente" ;;        # el paquete ya descargado, sin descomprimir
    esac
  done
  local argumentos=(17.0); [ -n "$destino" ] && argumentos+=("$destino")
  env -i PATH="$SIM/bin:/usr/bin:/bin" HOME="$SIM/home" TMPDIR="$SIM" TCEE_MUPDF_IOS_CONF="$CONF" TCEE_MUPDF_IOS_DIR="$DIR" \
    $(printf '%s\n' "$@" | grep '^SIM_') bash "$M/scripts/instalar_mupdf_ios.sh" "${argumentos[@]}" > "$SIM/salida.txt" 2>&1
  local codigo=$?
  [ -f "$SIM/python.aparte" ] && mv "$SIM/python.aparte" "$SIM/home/.tcee/mesa/bin/python"
  local motivo="" ultima
  ultima="$(tail -1 "$SIM/salida.txt")"
  [ "$codigo" = 0 ] || motivo="$motivo salió con $codigo (siempre 0);"
  if [ "$esperado" = "sí" ]; then
    case "$ultima" in "MuPDF del iPad: sí (MuPDF $VERSION desde sus fuentes, para $para;"*) ;; *) motivo="$motivo dice «${ultima}»;" ;; esac
    local f
    for f in guardar.o libmupdf.a libmupdf-third.a COPYING; do [ -s "$V/$carpeta/$f" ] || motivo="$motivo no dejó $carpeta/$f;"; done
    grep -q "^biblioteca build/$build$" "$V/$carpeta/libmupdf.a" 2>/dev/null || motivo="$motivo libmupdf.a no es la de $para;"
    [ -s "$V/$aprobado" ] || motivo="$motivo sin aprobar;"
    grep -q "^mupdf=$VERSION$" "$V/$aprobado" 2>/dev/null || motivo="$motivo la aprobación no dice la versión;"
    grep -q "^$clang -c -O2 -std=c11 -Wall $objetivo -I $V/fuente/include $M/app/mac/MuPDF/guardar.c -o " \
      "$SIM/llamadas.txt" || motivo="$motivo no compiló guardar.c para $para;"
  else
    case "$ultima" in "MuPDF del iPad: no ("*"). La app del iPad se fabrica sin guardar las marcas en el PDF.") ;;
      *) motivo="$motivo dice «${ultima}»;" ;; esac
    [ -e "$V/$carpeta/guardar.o" ] && [ -z "$previo" ] && motivo="$motivo dejó guardar.o sin poder;"
  fi
  # lo de cada caso
  for v in "$@"; do
    case "$v" in
      TEXTO=*) grep -qF "${v#TEXTO=}" "$SIM/salida.txt" || motivo="$motivo no dice «${v#TEXTO=}»;" ;;
      SIN_TEXTO=*) grep -qF "${v#SIN_TEXTO=}" "$SIM/salida.txt" && motivo="$motivo dice «${v#SIN_TEXTO=}»;" ;;
      LLAMADA=*) grep -qF -- "${v#LLAMADA=}" "$SIM/llamadas.txt" 2>/dev/null || motivo="$motivo sin la llamada «${v#LLAMADA=}»;" ;;
      SIN_LLAMADA=*) grep -qF -- "${v#SIN_LLAMADA=}" "$SIM/llamadas.txt" 2>/dev/null && motivo="$motivo con la llamada «${v#SIN_LLAMADA=}»;" ;;
      DESCARGA=1) grep -qF "$MUPDF_FUENTE_URL" "$SIM/descargas.txt" 2>/dev/null || motivo="$motivo no descargó de $MUPDF_FUENTE_URL;" ;;
      SIN_DESCARGA=1) [ -f "$SIM/descargas.txt" ] && motivo="$motivo descargó sin hacer falta;" ;;
      SIN_PAQUETE=1) [ -e "$V/$MUPDF_FUENTE_FICHERO" ] && motivo="$motivo se quedó con lo descargado;" ;;
      SIN_APROBAR=1) [ -e "$V/$aprobado" ] && motivo="$motivo lo aprobó;" ;;
      QUEDA=*) [ -e "$V/${v#QUEDA=}" ] || motivo="$motivo quitó ${v#QUEDA=};" ;;
      SIN_SUELTOS=1) [ -n "$(find "$V/fuente/build" -name '*.o' -o -name '*.d' 2>/dev/null)" ] && motivo="$motivo dejó los objetos sueltos;" ;;
      GUARDAR_CAMBIADO=1) sed -i '/^\/\* cambiado \*\/$/d' "$M/app/mac/MuPDF/guardar.c" ;;
    esac
  done
  if [ -z "$motivo" ]; then echo "✔ $nombre"; else echo "✘ $nombre:$motivo"; sed 's/^/    /' "$SIM/salida.txt" | tail -14; MALOS=$((MALOS + 1)); fi
}

OPC="$MUPDF_OPCIONES"
caso "la primera vez: descarga, comprueba, fabrica para el Mac y el simulador, prueba y aprueba" sí buenas DESCARGA=1 \
  "TEXTO=Descargando las fuentes de MuPDF $VERSION ($MUPDF_FUENTE_FICHERO" "TEXTO=Descargado y comprobado" \
  "LLAMADA=make generate (en fuente)" \
  "LLAMADA=make -j8 OUT=build/mac-arm64 $OPC CC=$SIM/bin/clang-mac CXX=$SIM/bin/clang++-mac XCFLAGS=-arch arm64 -mmacosx-version-min=13.0 -isysroot $SIM/sdk/MacOSX.sdk" \
  "LLAMADA=make -j8 OUT=build/sim-arm64 $OPC CC=$SIM/bin/clang-sim CXX=$SIM/bin/clang++-sim AR=$SIM/bin/ar-sim RANLIB=$SIM/bin/ranlib-sim XCFLAGS=-target arm64-apple-ios17.0-simulator -isysroot $SIM/sdk/iPhoneSimulator.sdk" \
  "LLAMADA=$V/fuente/build/mac-arm64/libmupdf.a $V/fuente/build/mac-arm64/libmupdf-third.a -lc++ -lm -o" \
  "LLAMADA=guardar_dos_caminos.py --c" "LLAMADA=--sin-dibujo" "LLAMADA=prueba_mesa_guardar.py" SIN_SUELTOS=1 \
  "TEXTO=La prueba de guardar, con MuPDF desde sus fuentes: Prueba de guardar: 30 de 30"
caso "la segunda vez: ni descarga, ni fabrica, ni vuelve a probar" sí buenas PREVIO=1 SIN_DESCARGA=1 "SIN_LLAMADA=make" \
  "SIN_LLAMADA=python" "SIN_TEXTO=Fabricando"
caso "otras opciones de fabricar: vuelve a fabricar y a probar, sin descargar" sí buenas PREVIO=1 SIN_DESCARGA=1 \
  "OPCIONES=$OPC tofu=no" "LLAMADA=make -j8 OUT=build/sim-arm64 $OPC tofu=no" "LLAMADA=guardar_dos_caminos.py"
caso "guardar.c cambiado: vuelve a probar, sin fabricar" sí buenas PREVIO=1 "OPCIONES=$OPC tofu=no" GUARDAR_CAMBIADO=1 \
  "SIN_LLAMADA=make -j8" "LLAMADA=guardar_dos_caminos.py" "LLAMADA=prueba_mesa_guardar.py"
caso "solo el paquete descargado: lo descomprime sin descargar" sí buenas PREVIO=1 SIN_DESCARGA=1 "SIN_TEXTO=Descargando" \
  "TEXTO=Descomprimiendo las fuentes" PREPARAR=paquete
caso "lo descargado no cumple su suma: no lo usa" no buenas CONF=suma-mala DESCARGA=1 SIN_PAQUETE=1 \
  "TEXTO=no coincide con su suma" "SIN_LLAMADA=make"
caso "lo descargado no tiene su tamaño: no lo usa" no buenas CONF=tamano-malo DESCARGA=1 SIN_PAQUETE=1 \
  "TEXTO=bytes, y app/ipad/mupdf.conf dice" "SIN_LLAMADA=make"
caso "sin conexión: no" no buenas SIM_SIN_RED=1 "TEXTO=no se pudo descargar de mupdf.com" SIN_PAQUETE=1
caso "las fuentes son de otra versión: no" no otras "TEXTO=no son las de MuPDF $VERSION" "SIN_LLAMADA=make"
caso "no se generan sus ficheros: no" no buenas SIM_GENERATE_FALLA=1 "TEXTO=no se pudieron generar sus ficheros"
caso "no compila para el Mac: no" no buenas SIM_MAKE_FALLA=mac-arm64 "TEXTO=MuPDF no compila para el Mac" SIN_APROBAR=1
caso "no compila para el simulador: no" no buenas SIM_MAKE_FALLA=sim-arm64 "TEXTO=MuPDF no compila para el simulador" \
  SIN_APROBAR=1
caso "no guarda como Python: no se aprueba" no buenas SIM_DOS_CAMINOS_MAL=1 "TEXTO=no guarda como Python" SIN_APROBAR=1 \
  "TEXTO=✗ resaltado: otro PDF" "SIN_LLAMADA=prueba_mesa_guardar.py"
caso "la prueba de guardar falla: no se aprueba" no buenas SIM_PRUEBA_MAL=1 "TEXTO=la prueba de guardar falla" SIN_APROBAR=1
caso "la herramienta de prueba dice otra versión: no" no buenas SIM_VERSION_HERRAMIENTA=1.0.0 \
  "TEXTO=la herramienta de prueba no arranca bien" SIN_APROBAR=1
caso "guardar.c no compila para el simulador: no" no buenas SIM_GUARDAR_NO_COMPILA=1 \
  "TEXTO=guardar.c no compila para el simulador"
caso "Mac sin chip de Apple: no" no buenas SIM_UNAME=x86_64 "TEXTO=no tiene chip de Apple" SIN_DESCARGA=1
caso "sin el Python de la Mesa: no" no buenas SIN_PYTHON=1 "TEXTO=falta el Python de la Mesa" SIN_DESCARGA=1
caso "sin las herramientas del simulador: no" no buenas SIM_SIN_XCODE=1 "TEXTO=faltan las herramientas de Xcode" SIN_DESCARGA=1

# 0.61: el iPad de verdad (segundo argumento «dispositivo»). Primero el iPad solo y luego el simulador encima; después, al revés
caso "el iPad, la primera vez: descarga, fabrica para el Mac y para el iPad (no el simulador), prueba y aprueba" sí buenas \
  DESTINO=dispositivo DESCARGA=1 "LLAMADA=make generate (en fuente)" \
  "LLAMADA=make -j8 OUT=build/mac-arm64 $OPC CC=$SIM/bin/clang-mac CXX=$SIM/bin/clang++-mac XCFLAGS=-arch arm64 -mmacosx-version-min=13.0 -isysroot $SIM/sdk/MacOSX.sdk" \
  "LLAMADA=make -j8 OUT=build/dev-arm64 $OPC CC=$SIM/bin/clang-dev CXX=$SIM/bin/clang++-dev AR=$SIM/bin/ar-dev RANLIB=$SIM/bin/ranlib-dev XCFLAGS=-target arm64-apple-ios17.0 -isysroot $SIM/sdk/iPhoneOS.sdk" \
  "SIN_LLAMADA=OUT=build/sim-arm64" "LLAMADA=guardar_dos_caminos.py --c" "LLAMADA=--sin-dibujo" "LLAMADA=prueba_mesa_guardar.py" \
  SIN_SUELTOS=1 "TEXTO=Fabricando MuPDF para el iPad…" QUEDA=fabricado-mac-arm64.txt QUEDA=fabricado-dispositivo.txt
caso "el iPad, la segunda vez: ni descarga, ni fabrica, ni vuelve a probar" sí buenas DESTINO=dispositivo PREVIO=1 SIN_DESCARGA=1 \
  "SIN_LLAMADA=make" "SIN_LLAMADA=python" "SIN_TEXTO=Fabricando"
caso "el simulador, después del iPad: lo suyo, sin tocar lo del iPad" sí buenas PREVIO=1 SIN_DESCARGA=1 \
  "LLAMADA=OUT=build/sim-arm64" "SIN_LLAMADA=OUT=build/dev-arm64" QUEDA=dispositivo/guardar.o QUEDA=aprobado-dispositivo \
  QUEDA=fabricado-dispositivo.txt
caso "el iPad, después del simulador: nada que hacer otra vez" sí buenas DESTINO=dispositivo PREVIO=1 SIN_DESCARGA=1 \
  "SIN_LLAMADA=make" "SIN_LLAMADA=python" QUEDA=aprobado
caso "el iPad, con guardar.c cambiado: vuelve a probar, sin fabricar" sí buenas DESTINO=dispositivo PREVIO=1 GUARDAR_CAMBIADO=1 \
  "SIN_LLAMADA=make -j8" "LLAMADA=guardar_dos_caminos.py" "LLAMADA=prueba_mesa_guardar.py"
caso "el simulador solo (para lo que sigue)" sí buenas "LLAMADA=OUT=build/sim-arm64"
caso "el iPad, tras el simulador solo: le valen las del Mac que dejó el simulador" sí buenas DESTINO=dispositivo PREVIO=1 \
  SIN_DESCARGA=1 "SIN_LLAMADA=OUT=build/mac-arm64" "LLAMADA=OUT=build/dev-arm64" "LLAMADA=guardar_dos_caminos.py" QUEDA=aprobado
caso "el iPad: no compila para él: no" no buenas DESTINO=dispositivo SIM_MAKE_FALLA=dev-arm64 \
  "TEXTO=MuPDF no compila para el iPad" SIN_APROBAR=1
caso "el iPad: guardar.c no compila para él: no" no buenas DESTINO=dispositivo SIM_GUARDAR_NO_COMPILA=1 \
  "TEXTO=guardar.c no compila para el iPad"
caso "el iPad: sin el SDK iphoneos: no" no buenas DESTINO=dispositivo SIM_SIN_IPHONEOS=1 \
  "TEXTO=faltan las herramientas de Xcode para el iPad (el SDK iphoneos)" SIN_DESCARGA=1
caso "el iPad, en un Mac sin chip de Apple: no" no buenas DESTINO=dispositivo SIM_UNAME=x86_64 \
  "TEXTO=MuPDF se prueba en él para arm64" SIN_DESCARGA=1
caso "otro destino: no" no buenas DESTINO=reloj "TEXTO=no sé fabricarlo para «reloj»" SIN_DESCARGA=1

# lo fijo del repositorio: la versión del Mac, la dirección de Artifex con su nombre, el tamaño y la suma
TOTAL=$((TOTAL + 1))
VERSION_MAC="$(. "$MAIN/app/mac/mupdf.conf"; echo "$MUPDF_VERSION")"
if [ "$VERSION_MAC" = "$VERSION" ] && [ "$MUPDF_FUENTE_URL" = "https://mupdf.com/downloads/archive/$MUPDF_FUENTE_FICHERO" ] \
   && [ "$MUPDF_FUENTE_FICHERO" = "mupdf-$VERSION-source.tar.gz" ] \
   && grep -qE '^MUPDF_FUENTE_SHA256="[0-9a-f]{64}"$' "$MAIN/app/ipad/mupdf.conf" \
   && grep -qE '^MUPDF_FUENTE_BYTES=[0-9]+$' "$MAIN/app/ipad/mupdf.conf"; then
  echo "✔ app/ipad/mupdf.conf: la versión del Mac ($VERSION), de mupdf.com, con su tamaño y su suma"
else
  echo "✘ app/ipad/mupdf.conf: no es la versión del Mac ($VERSION frente a $VERSION_MAC) o le falta la dirección, el tamaño o la suma"
  MALOS=$((MALOS + 1))
fi
[ $MALOS = 0 ] && echo "MuPDF del iPad: $TOTAL de $TOTAL" || echo "MuPDF del iPad: $MALOS de $TOTAL casos fallan"
exit $MALOS
