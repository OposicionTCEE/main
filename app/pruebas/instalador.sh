#!/bin/bash
# Prueba de scripts/instalar_app.sh sin Mac (en la nube): un Mac simulado con comandos falsos (swiftc, xcrun, codesign, curl,
# uname, xattr…) y doce casos. Desde la 0.14: todo bien; fallan las pruebas del visor; no compilan las pruebas; no compila la
# app. Desde la 0.16, PDFium (VISOR.md §10) con un paquete falso hecho aquí: ya sacado, solo el paquete, descargado, paquete con
# la suma mal y sin red, Mac sin chip de Apple, con PDFium no compila la app, con PDFium fallan las pruebas. Desde la 0.30, la
# medida de la memoria apartada (VISOR.md §9): con PDFium y el libro del corpus, tres medidas con sus ajustes de malloc; sin
# el libro, ninguna; si la medida falla, se instala igual. Desde la 0.31, que la app nueva lleve MallocSpaceEfficient=1 en
# Info.plist (LSEnvironment).
# Comprueba el código de salida, si la app «anterior» sigue instalada, qué se pasa a swiftc (la app sin Pruebas/; las pruebas
# sin TCEE.swift; con PDFium, el módulo CPDFium, -lpdfium y el rpath de cada uno), si la app lleva la biblioteca y sus licencias
# y lo que dice Info.plist de PDFium. No compila Swift de verdad: eso solo se ve en el Mac (VISOR.md §8 y §11).
# Uso: bash app/pruebas/instalador.sh   (sale con 0 si todo está bien)

set -u
MAIN="$(cd "$(dirname "$0")/../.." && pwd)"
SIM="$(mktemp -d "${TMPDIR:-/tmp}/sim-instalador.XXXXXX")"
trap 'rm -rf "$SIM"' EXIT
mkdir -p "$SIM/bin" "$SIM/home" "$SIM/sdk/MacOSX.sdk" "$SIM/TCEE/main/scripts" "$SIM/TCEE/main/app"
cp -r "$MAIN/app/mac" "$SIM/TCEE/main/app/mac"
cp "$MAIN/scripts/instalar_app.sh" "$SIM/TCEE/main/scripts/"
printf '#!/bin/bash\necho "(instalar_mesa simulado)"\n' > "$SIM/TCEE/main/scripts/instalar_mesa.sh"

# Un paquete de PDFium falso, con la forma del de verdad, y sus sumas en la copia de pdfium.conf del Mac simulado
P="$SIM/paquete"
mkdir -p "$P/lib" "$P/include" "$P/licenses"
echo "biblioteca falsa" > "$P/lib/libpdfium.dylib"
for h in fpdfview.h fpdf_edit.h fpdf_text.h fpdf_doc.h; do echo "/* $h falsa */" > "$P/include/$h"; done
echo "/* fpdfview.h original */" > "$P/include/fpdfview.h.orig"
echo "licencia falsa" > "$P/LICENSE"; echo "pdfium falsa" > "$P/licenses/pdfium.txt"
printf 'MAJOR=160\nMINOR=0\nBUILD=8193\nPATCH=0\n' > "$P/VERSION"
(cd "$P" && tar -czf "$SIM/pdfium-mac-arm64.tgz" LICENSE VERSION lib include licenses)
echo "esto no es el paquete" > "$SIM/paquete-malo.tgz"
SUMA_TGZ="$(sha256sum "$SIM/pdfium-mac-arm64.tgz" | cut -d' ' -f1)"
SUMA_DYLIB="$(sha256sum "$P/lib/libpdfium.dylib" | cut -d' ' -f1)"
CONF="$SIM/TCEE/main/app/mac/pdfium.conf"
sed -i -e "s|^PDFIUM_SHA256_MAC=.*|PDFIUM_SHA256_MAC=\"$SUMA_TGZ\"|" -e "s|^PDFIUM_SHA256_DYLIB=.*|PDFIUM_SHA256_DYLIB=\"$SUMA_DYLIB\"|" "$CONF"
# shellcheck disable=SC1090
. "$CONF"
DIRPDF="$SIM/home/.tcee/pdfium/${PDFIUM_VERSION//\//-}"

# El programa de pruebas falso: con --apartada (0.30) dice qué ajuste de malloc le llegó; si no, «aciertan» o fallan
cat > "$SIM/pruebas-visor-falso" <<'EOF'
#!/bin/bash
if [ "${1:-}" = "--apartada" ]; then
  [ -n "${SIM_FALLO_APARTADA:-}" ] && { echo "fallo simulado de la medida" >&2; exit 3; }
  echo "Memoria apartada (${3:-?}): simulada; MallocLargeCache=${MallocLargeCache:--} MallocSpaceEfficient=${MallocSpaceEfficient:--}; $(basename "$2")"
  exit 0
fi
echo "Pruebas del visor: 1 de 1 aciertan (simulado)"
exit __FALLA__
EOF

cat > "$SIM/bin/swiftc" <<EOF
#!/bin/bash
[ "\$1" = "--version" ] && { echo "Swift version 6.3 (simulado)"; exit 0; }
salida=""; prev=""; for a in "\$@"; do [ "\$prev" = "-o" ] && salida="\$a"; prev="\$a"; done
echo "\$*" >> "$SIM/llamadas.txt"
con_pdfium=""; case " \$* " in *" -lpdfium "*) con_pdfium=1 ;; esac
case "\$salida" in
  */pruebas-visor)
    [ -n "\${SIM_FALLO_COMPILAR_PRUEBAS:-}" ] && { echo "error: simulado"; exit 1; }
    falla=""; [ -n "\${SIM_FALLO_PRUEBAS:-}" ] && falla=1
    [ -n "\${SIM_FALLO_PRUEBAS_CON_PDFIUM:-}" ] && [ -n "\$con_pdfium" ] && falla=1
    sed "s/__FALLA__/\${falla:-0}/" "$SIM/pruebas-visor-falso" > "\$salida"
    chmod +x "\$salida" ;;
  *) [ -n "\${SIM_FALLO_APP:-}" ] && { echo "error: simulado"; exit 1; }
     [ -n "\${SIM_FALLO_APP_CON_PDFIUM:-}" ] && [ -n "\$con_pdfium" ] && { echo "error: simulado con PDFium"; exit 1; }
     echo binario > "\$salida" ;;
esac
EOF
cat > "$SIM/bin/xcrun" <<EOF
#!/bin/bash
case "\$1" in --find) echo "$SIM/bin/swiftc" ;; --show-sdk-path) echo "$SIM/sdk/MacOSX.sdk" ;; --show-sdk-version) echo 26.0 ;; esac
EOF
cat > "$SIM/bin/curl" <<EOF
#!/bin/bash
echo "curl \$*" >> "$SIM/descargas.txt"
[ -n "\${SIM_SIN_RED:-}" ] && exit 6
salida=""; prev=""; for a in "\$@"; do [ "\$prev" = "-o" ] && salida="\$a"; prev="\$a"; done
cp "$SIM/pdfium-mac-arm64.tgz" "\$salida"
EOF
cat > "$SIM/bin/uname" <<'EOF'
#!/bin/bash
[ "${1:-}" = "-m" ] && { echo "${SIM_UNAME:-arm64}"; exit 0; }
/bin/uname "$@"
EOF
printf '#!/bin/bash\necho /Library/Developer/CommandLineTools\n' > "$SIM/bin/xcode-select"
printf '#!/bin/bash\necho 26.5.2\n' > "$SIM/bin/sw_vers"
for c in plutil iconutil codesign pkill open xattr; do printf '#!/bin/bash\nexit 0\n' > "$SIM/bin/$c"; done
printf '#!/bin/bash\nexit 1\n' > "$SIM/bin/pgrep"
chmod +x "$SIM/bin/"*

MALOS=0
TOTAL=0
# caso NOMBRE SALIDA(0|1) APP(nueva|anterior) PDFIUM(con|sin|-) PREPARAR(sacado|paquete|nada|malo) [VAR=valor…]
caso() {
  local nombre="$1" esperada="$2" app="$3" pdfium="$4" preparar="$5"; shift 5
  TOTAL=$((TOTAL + 1))
  rm -rf "$SIM/home/Applications" "$SIM/home/.tcee" "$SIM/llamadas.txt" "$SIM/descargas.txt"
  mkdir -p "$SIM/home/Applications/TCEE.app" "$DIRPDF"; echo anterior > "$SIM/home/Applications/TCEE.app/marca"
  local libro=1 falla_medida="" a
  for a in "$@"; do
    [ "$a" = "SIM_SIN_LIBRO=1" ] && libro=""
    [ "$a" = "SIM_FALLO_APARTADA=1" ] && falla_medida=1
  done
  if [ -n "$libro" ]; then mkdir -p "$SIM/home/.tcee/corpus"; echo "pdf falso" > "$SIM/home/.tcee/corpus/libro-degrauwe.pdf"; fi
  case "$preparar" in
    sacado) tar -xzf "$SIM/pdfium-mac-arm64.tgz" -C "$DIRPDF" ;;
    paquete) cp "$SIM/pdfium-mac-arm64.tgz" "$DIRPDF/" ;;
    malo) cp "$SIM/paquete-malo.tgz" "$DIRPDF/pdfium-mac-arm64.tgz" ;;
  esac
  env -i PATH="$SIM/bin:/usr/bin:/bin" HOME="$SIM/home" TMPDIR="$SIM" "$@" bash "$SIM/TCEE/main/scripts/instalar_app.sh" > "$SIM/salida.txt" 2>&1
  local codigo=$? quedo="nueva" motivo=""
  local A="$SIM/home/Applications/TCEE.app"
  [ -f "$A/marca" ] && quedo="anterior"
  [ "$codigo" = "$esperada" ] || motivo="$motivo salida $codigo (esperada $esperada);"
  [ "$quedo" = "$app" ] || motivo="$motivo app $quedo (esperada $app);"
  # la app se compila sin app/mac/Pruebas; las pruebas, sin TCEE.swift
  local app_llamadas pruebas_llamadas
  app_llamadas="$(grep -- "-o .*/TCEE.app/Contents/MacOS/TCEE" "$SIM/llamadas.txt" 2>/dev/null | tail -1)"
  pruebas_llamadas="$(grep -- "-o .*/pruebas-visor" "$SIM/llamadas.txt" 2>/dev/null | tail -1)"
  if printf '%s' "$app_llamadas" | grep -q "/Pruebas/"; then motivo="$motivo la app se compiló con Pruebas/;"; fi
  if printf '%s' "$pruebas_llamadas" | grep -q "TCEE.swift"; then motivo="$motivo las pruebas se compilaron con TCEE.swift;"; fi
  if [ "$quedo" = "nueva" ] && [ "$pdfium" = "con" ]; then
    printf '%s' "$app_llamadas" | grep -q -- "-I .*/CPDFium .*-lpdfium .*-rpath -Xlinker @executable_path/../Frameworks" \
      || motivo="$motivo la app no se enlazó con PDFium y su rpath;"
    printf '%s' "$pruebas_llamadas" | grep -q -- "-lpdfium .*-rpath -Xlinker $DIRPDF/lib" || motivo="$motivo las pruebas no se enlazaron con PDFium;"
    printf '%s' "$app_llamadas" | grep -q -- "-apple-macos13.0" || motivo="$motivo la app no es para macOS 13;"
    [ -f "$A/Contents/Frameworks/libpdfium.dylib" ] || motivo="$motivo la app no lleva libpdfium.dylib;"
    [ -f "$A/Contents/Resources/PDFium/LICENSE" ] && [ -f "$A/Contents/Resources/PDFium/licenses/pdfium.txt" ] \
      || motivo="$motivo la app no lleva las licencias de PDFium;"
    grep -q "<string>$PDFIUM_VERSION_LARGA ($PDFIUM_VERSION)</string>" "$A/Contents/Info.plist" || motivo="$motivo Info.plist no dice la versión de PDFium;"
    [ -f "$DIRPDF/lib/libpdfium.dylib" ] || motivo="$motivo no quedó la biblioteca en ~/.tcee/pdfium;"
  fi
  if [ "$quedo" = "nueva" ] && [ "$pdfium" = "sin" ]; then
    printf '%s' "$app_llamadas" | grep -q -- "-lpdfium" && motivo="$motivo la app se enlazó con PDFium;"
    [ -e "$A/Contents/Frameworks/libpdfium.dylib" ] && motivo="$motivo la app lleva libpdfium.dylib;"
    grep -q "<string>no: " "$A/Contents/Info.plist" || motivo="$motivo Info.plist no dice por qué no hay PDFium;"
    grep -q "Aviso: la app se fabrica sin PDFium" "$SIM/salida.txt" || motivo="$motivo no avisa de que va sin PDFium;"
  fi
  # 0.31: la app nueva arranca con MallocSpaceEfficient=1 (Info.plist, LSEnvironment), con PDFium o sin él
  if [ "$quedo" = "nueva" ]; then
    tr -d ' \t\n' < "$A/Contents/Info.plist" \
      | grep -q '<key>LSEnvironment</key><dict><key>MallocSpaceEfficient</key><string>1</string></dict>' \
      || motivo="$motivo Info.plist no pone MallocSpaceEfficient=1;"
  fi
  # 0.30: la memoria apartada, solo con PDFium y el libro; tres medidas, cada una con su ajuste de malloc
  if [ "$quedo" = "nueva" ] && [ "$pdfium" = "con" ] && [ -n "$libro" ]; then
    grep -q "^Memoria apartada del motor (solo informa" "$SIM/salida.txt" || motivo="$motivo no mide la memoria apartada;"
    if [ -n "$falla_medida" ]; then
      [ "$(grep -c "fallo simulado de la medida" "$SIM/salida.txt")" = 3 ] || motivo="$motivo no se ven los fallos de la medida;"
    else
      grep -q "^  Memoria apartada (malloc como viene): simulada; MallocLargeCache=- MallocSpaceEfficient=-; libro-degrauwe.pdf" \
        "$SIM/salida.txt" || motivo="$motivo falta la medida con malloc como viene;"
      grep -q "^  Memoria apartada (MallocLargeCache=0): simulada; MallocLargeCache=0 MallocSpaceEfficient=-;" "$SIM/salida.txt" \
        || motivo="$motivo falta la medida con MallocLargeCache=0;"
      grep -q "^  Memoria apartada (MallocSpaceEfficient=1): simulada; MallocLargeCache=- MallocSpaceEfficient=1;" "$SIM/salida.txt" \
        || motivo="$motivo falta la medida con MallocSpaceEfficient=1;"
    fi
  elif grep -q "Memoria apartada" "$SIM/salida.txt"; then
    motivo="$motivo mide la memoria apartada sin PDFium o sin el libro;"
  fi
  case "$preparar" in
    nada) grep -q "pdfium-mac-arm64.tgz" "$SIM/descargas.txt" 2>/dev/null || motivo="$motivo no descargó el paquete;" ;;
    sacado) [ -f "$SIM/descargas.txt" ] && motivo="$motivo descargó sin hacer falta;" ;;
  esac
  if [ -z "$motivo" ]; then echo "✔ $nombre"; else echo "✘ $nombre:$motivo"; sed 's/^/    /' "$SIM/salida.txt" | tail -12; MALOS=$((MALOS + 1)); fi
}

caso "todo bien (PDFium ya sacado)" 0 nueva con sacado
caso "solo el paquete de PDFium: lo saca" 0 nueva con paquete
caso "sin PDFium en el Mac: lo descarga" 0 nueva con nada
caso "paquete con la suma mal y sin red: sin PDFium" 0 nueva sin malo SIM_SIN_RED=1
caso "Mac sin chip de Apple: sin PDFium" 0 nueva sin sacado SIM_UNAME=x86_64
caso "con PDFium no compila la app: sin PDFium" 0 nueva sin sacado SIM_FALLO_APP_CON_PDFIUM=1
caso "con PDFium fallan las pruebas: sin PDFium" 0 nueva sin sacado SIM_FALLO_PRUEBAS_CON_PDFIUM=1
caso "fallan las pruebas" 1 anterior - sacado SIM_FALLO_PRUEBAS=1
caso "no compilan las pruebas" 1 anterior - sacado SIM_FALLO_COMPILAR_PRUEBAS=1
caso "no compila la app" 1 anterior - sacado SIM_FALLO_APP=1
caso "sin el libro del corpus: no mide la memoria apartada" 0 nueva con sacado SIM_SIN_LIBRO=1
caso "falla la medida de la memoria apartada: se instala igual" 0 nueva con sacado SIM_FALLO_APARTADA=1
[ $MALOS = 0 ] && echo "Instalador: $TOTAL de $TOTAL" || echo "Instalador: $MALOS de $TOTAL casos fallan"
exit $MALOS
