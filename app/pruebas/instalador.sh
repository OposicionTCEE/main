#!/bin/bash
# Prueba de scripts/instalar_app.sh sin Mac (en la nube): un Mac simulado con comandos falsos (swiftc, xcrun, codesign, curl,
# uname, xattr…) y once casos. Desde la 0.14: todo bien; fallan las pruebas del visor; no compilan las pruebas; no compila la
# app. Desde la 0.16, PDFium (VISOR.md §10) con un paquete falso hecho aquí: ya sacado, solo el paquete, descargado, paquete con
# la suma mal y sin red, Mac sin chip de Apple, con PDFium no compila la app, con PDFium fallan las pruebas. Desde la 0.31, que la
# app nueva lleve MallocSpaceEfficient=1 en Info.plist (LSEnvironment). La medida de la memoria apartada (0.30–0.31) ya no se hace
# al instalar desde la 0.32: ninguna línea «Memoria apartada». De la 0.36 a la 0.54, la prueba fija del visor: el instalador la
# dejaba pendiente (~/.tcee/visor/prueba-fija-pendiente) si la app nueva llevaba PDFium, estaba el libro del corpus y, desde el
# 20/12/2026, se había pedido (~/.tcee/visor/prueba-fija-tras-instalar). Desde la 0.55 (F5) ya no hay prueba fija: en ningún
# caso la deja pendiente ni habla de ella, aunque quede una petición de antes (SIM_PIDE_PRUEBA_FIJA=1; el caso «sin el libro
# del corpus» se quitó). Y, sin PDFium, el aviso dice que la Mesa no podrá abrir PDF (ya no hay visor de Apple de reserva).
# Desde la 0.57 (F6), el paso 5, MuPDF en C (scripts/instalar_mupdf.sh), con un PyMuPDF falso en el Python de la Mesa
# (SIM_MESA=1): sin el Python de la Mesa, no; con él, copia MuPDF, fabrica la herramienta con clang, la prueba y la aprueba con
# su suma; si los dos caminos no salen iguales, no la aprueba (y quita la aprobación de antes); otra versión de PyMuPDF, no; si
# la herramienta no compila, no; sin PDFium, no (no hay con qué comparar el dibujo). En ningún caso para la instalación.
# Desde la 0.60.2, el paso 6: las copias de prueba «(copia Mesa)», a la Papelera (con Spotlight y osascript de mentira,
# SIM_COPIAS=1: solo las copias, no el original, con la cuenta y la lista); sin ellos, dice que no las buscó.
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
cp "$MAIN/scripts/instalar_mupdf.sh" "$SIM/TCEE/main/scripts/"
cp "$MAIN/scripts/papelera_copias_mesa.sh" "$SIM/TCEE/main/scripts/"

# 0.57: un PyMuPDF falso (su biblioteca y sus cabeceras) y su suma en la copia de mupdf.conf del Mac simulado
mkdir -p "$SIM/pymupdf/mupdf-devel/include/mupdf/fitz"
echo "mupdf falsa" > "$SIM/pymupdf/libmupdf.dylib"
echo '#define FZ_VERSION "1.26.10"' > "$SIM/pymupdf/mupdf-devel/include/mupdf/fitz/version.h"
sed -i "s|^MUPDF_SHA256_DYLIB=.*|MUPDF_SHA256_DYLIB=\"$(sha256sum "$SIM/pymupdf/libmupdf.dylib" | cut -d' ' -f1)\"|" \
  "$SIM/TCEE/main/app/mac/mupdf.conf"

# Un paquete de PDFium falso, con la forma del de verdad, y sus sumas en la copia de pdfium.conf del Mac simulado
P="$SIM/paquete"
mkdir -p "$P/lib" "$P/include" "$P/licenses"
echo "biblioteca falsa" > "$P/lib/libpdfium.dylib"
for h in fpdfview.h fpdf_edit.h fpdf_text.h fpdf_doc.h fpdf_annot.h fpdf_formfill.h; do echo "/* $h falsa */" > "$P/include/$h"; done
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

# El programa de pruebas falso: «aciertan» o fallan
cat > "$SIM/pruebas-visor-falso" <<'EOF'
#!/bin/bash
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
case "\$1" in --find) [ "\${2:-}" = clang ] && echo "$SIM/bin/clang" || echo "$SIM/bin/swiftc" ;; --show-sdk-path) echo "$SIM/sdk/MacOSX.sdk" ;; --show-sdk-version) echo 26.0 ;; esac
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
# 0.57: clang (la herramienta falsa dice su versión), otool e install_name_tool, y el Python de la Mesa con su PyMuPDF falso
cat > "$SIM/bin/clang" <<EOF
#!/bin/bash
echo "clang \$*" >> "$SIM/llamadas.txt"
[ -n "\${SIM_FALLO_CLANG:-}" ] && { echo "error: simulado en guardar.c"; exit 1; }
salida=""; prev=""; for a in "\$@"; do [ "\$prev" = "-o" ] && salida="\$a"; prev="\$a"; done
printf '#!/bin/bash\\necho "tcee-guardar con MuPDF 1.26.10"\\n' > "\$salida"; chmod +x "\$salida"
EOF
printf '#!/bin/bash\necho "$2:"\necho "@rpath/libmupdf.dylib"\n' > "$SIM/bin/otool"
cat > "$SIM/bin/install_name_tool" <<EOF
#!/bin/bash
echo "install_name_tool \$*" >> "$SIM/llamadas.txt"
EOF
cat > "$SIM/python-mesa-falso" <<EOF
#!/bin/bash
case "\$*" in
  *"pymupdf.__file__"*) echo "$SIM/pymupdf" ;;
  *VersionBind*) echo "\${SIM_PYMUPDF:-1.26.5}" ;;
  *guardar_dos_caminos.py*) echo "python \$*" >> "$SIM/llamadas.txt"
    [ -n "\${SIM_DOS_CAMINOS_MAL:-}" ] && { echo "  ✗ simulado"; echo "Guardar por los dos caminos: 0 de 1 iguales"; exit 1; }
    echo "Guardar por los dos caminos: 1 de 1 iguales (simulado)" ;;
  *prueba_mesa_guardar.py*) echo "Todo bien." ;;
esac
EOF
printf '#!/bin/bash\nexit 1\n' > "$SIM/bin/pgrep"
# 0.60.2: Spotlight y osascript de mentira (el paso 6, las copias de prueba a la Papelera), en otra carpeta que solo pone en el
# PATH el caso que los pide (SIM_COPIAS=1)
mkdir -p "$SIM/bin-copias"
cat > "$SIM/bin-copias/mdfind" <<EOF
#!/bin/bash
echo "$SIM/home/Documentos/Libro (copia Mesa).pdf"
echo "$SIM/home/Documentos/Libro.pdf"
EOF
cat > "$SIM/bin-copias/osascript" <<'EOF'
#!/bin/bash
f="${@: -1}"; cat > /dev/null; mkdir -p "$HOME/.Trash" && mv "$f" "$HOME/.Trash/" && echo "sí"
EOF
chmod +x "$SIM/bin/"* "$SIM/bin-copias/"*

MALOS=0
TOTAL=0
# caso NOMBRE SALIDA(0|1) APP(nueva|anterior) PDFIUM(con|sin|-) PREPARAR(sacado|paquete|nada|malo) [VAR=valor…]
caso() {
  local nombre="$1" esperada="$2" app="$3" pdfium="$4" preparar="$5"; shift 5
  TOTAL=$((TOTAL + 1))
  rm -rf "$SIM/home/Applications" "$SIM/home/.tcee" "$SIM/llamadas.txt" "$SIM/descargas.txt"
  mkdir -p "$SIM/home/Applications/TCEE.app" "$DIRPDF"; echo anterior > "$SIM/home/Applications/TCEE.app/marca"
  mkdir -p "$SIM/home/.tcee/corpus"; echo "pdf falso" > "$SIM/home/.tcee/corpus/libro-degrauwe.pdf"
  local peticion="$SIM/home/.tcee/visor/prueba-fija-tras-instalar"
  case " $* " in *" SIM_PIDE_PRUEBA_FIJA=1 "*) mkdir -p "$SIM/home/.tcee/visor"; : > "$peticion" ;; esac
  local con_mesa=""
  case " $* " in *" SIM_MESA=1 "*) con_mesa=1; mkdir -p "$SIM/home/.tcee/mesa/bin"
    cp "$SIM/python-mesa-falso" "$SIM/home/.tcee/mesa/bin/python"; chmod +x "$SIM/home/.tcee/mesa/bin/python" ;; esac
  case " $* " in *" SIM_APROBADO_VIEJO=1 "*) mkdir -p "$SIM/home/.tcee/mupdf"; echo "herramienta=vieja" > "$SIM/home/.tcee/mupdf/aprobado" ;; esac
  case "$preparar" in
    sacado) tar -xzf "$SIM/pdfium-mac-arm64.tgz" -C "$DIRPDF" ;;
    paquete) cp "$SIM/pdfium-mac-arm64.tgz" "$DIRPDF/" ;;
    malo) cp "$SIM/paquete-malo.tgz" "$DIRPDF/pdfium-mac-arm64.tgz" ;;
  esac
  local camino="$SIM/bin:/usr/bin:/bin" copias=""
  case " $* " in *" SIM_COPIAS=1 "*) copias=1; camino="$SIM/bin-copias:$camino"
    mkdir -p "$SIM/home/Documentos"; echo pdf > "$SIM/home/Documentos/Libro (copia Mesa).pdf"; echo pdf > "$SIM/home/Documentos/Libro.pdf"
    mkdir -p "$SIM/TCEE/temario/3.A.1"; echo pdf > "$SIM/TCEE/temario/3.A.1/3.A.1 (copia Mesa 2).pdf" ;; esac
  env -i PATH="$camino" HOME="$SIM/home" TMPDIR="$SIM" "$@" bash "$SIM/TCEE/main/scripts/instalar_app.sh" > "$SIM/salida.txt" 2>&1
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
    # 0.55: sin PDFium, la Mesa no abre PDF (ya no dibuja con el visor de Apple)
    grep -q "la Mesa no podrá abrir PDF" "$SIM/salida.txt" || motivo="$motivo no dice que la Mesa no podrá abrir PDF;"
    grep -q "visor de Apple" "$SIM/salida.txt" && motivo="$motivo aún habla del visor de Apple;"
  fi
  # 0.31: la app nueva arranca con MallocSpaceEfficient=1 (Info.plist, LSEnvironment), con PDFium o sin él
  if [ "$quedo" = "nueva" ]; then
    tr -d ' \t\n' < "$A/Contents/Info.plist" \
      | grep -q '<key>LSEnvironment</key><dict><key>MallocSpaceEfficient</key><string>1</string></dict>' \
      || motivo="$motivo Info.plist no pone MallocSpaceEfficient=1;"
  fi
  # 0.32: ya no se mide la memoria apartada al instalar
  if grep -q "Memoria apartada" "$SIM/salida.txt"; then motivo="$motivo aún mide la memoria apartada;"; fi
  # 0.55: ya no hay prueba fija del visor (0.36–0.54): nunca la deja pendiente ni habla de ella, aunque se haya pedido
  [ -e "$SIM/home/.tcee/visor/prueba-fija-pendiente" ] && motivo="$motivo dejó pendiente la prueba fija, que ya no existe;"
  grep -qi "prueba fija" "$SIM/salida.txt" && motivo="$motivo habla de la prueba fija, que ya no existe;"
  # 0.57: el paso 5 (MuPDF en C) nunca para la instalación; sin el Python de la Mesa, no aprueba nada
  local M="$SIM/home/.tcee/mupdf" esperado="" v
  if [ "$quedo" = "nueva" ]; then
    for v in "$@"; do case "$v" in SIM_ESPERA_MUPDF=*) esperado="${v#SIM_ESPERA_MUPDF=}" ;; esac; done
    [ -z "$con_mesa" ] && [ -z "$esperado" ] && esperado="no (falta el Python de la Mesa"
    if [ "$esperado" = "sí" ]; then
      grep -q "MuPDF en C: sí (MuPDF 1.26.10, de PyMuPDF 1.26.5" "$SIM/salida.txt" || motivo="$motivo no dice que aprueba MuPDF en C;"
      [ -f "$M/aprobado" ] && grep -q "^herramienta=$(sha256sum "$M/tcee-guardar" 2>/dev/null | cut -d' ' -f1)$" "$M/aprobado" \
        || motivo="$motivo la aprobación no lleva la suma de la herramienta;"
      grep -q "^mupdf=1.26.10$" "$M/aprobado" 2>/dev/null || motivo="$motivo la aprobación no dice la versión de MuPDF;"
      [ -f "$M/1.26.10/lib/libmupdf.dylib" ] && [ -f "$M/1.26.10/include/mupdf/fitz/version.h" ] \
        || motivo="$motivo no copió MuPDF a ~/.tcee/mupdf/1.26.10;"
      grep -q "^clang .*MuPDF/guardar.c .*MuPDF/principal.c .*/.tcee/mupdf/1.26.10/lib/libmupdf.dylib" "$SIM/llamadas.txt" \
        || motivo="$motivo no fabricó la herramienta con su MuPDF;"
      grep -q "^install_name_tool -change @rpath/libmupdf.dylib $M/1.26.10/lib/libmupdf.dylib" "$SIM/llamadas.txt" \
        || motivo="$motivo la herramienta no carga su copia de MuPDF por la ruta entera;"
      grep -q "^python .*guardar_dos_caminos.py --c .* --visor .*/pruebas-visor" "$SIM/llamadas.txt" \
        || motivo="$motivo no comparó los dos caminos con el programa de las pruebas del visor;"
    else
      grep -qF "MuPDF en C: $esperado" "$SIM/salida.txt" || motivo="$motivo no dice «MuPDF en C: ${esperado}»;"
      [ -e "$M/aprobado" ] && motivo="$motivo dejó una aprobación;"
    fi
  fi
  # 0.60.2: el paso 6, las copias de prueba de la Mesa a la Papelera (con Spotlight y osascript de mentira); sin ellos, lo dice
  if [ "$quedo" = "nueva" ]; then
    if [ -n "$copias" ]; then
      [ -e "$SIM/home/.Trash/Libro (copia Mesa).pdf" ] && [ -e "$SIM/home/.Trash/3.A.1 (copia Mesa 2).pdf" ] \
        || motivo="$motivo no llevó las copias de prueba a la Papelera;"
      [ -e "$SIM/home/Documentos/Libro.pdf" ] || motivo="$motivo se llevó el original;"
      grep -q "Llevadas a la Papelera: 2 de 2" "$SIM/salida.txt" || motivo="$motivo no dice cuántas copias llevó;"
      [ -f "$SIM/home/.tcee/mesa/copias-papelera.txt" ] || motivo="$motivo no apuntó la lista de las copias;"
    else
      grep -q "Copias de prueba de la Mesa: este Mac no tiene mdfind" "$SIM/salida.txt" || motivo="$motivo no dice que no buscó las copias;"
    fi
  fi
  rm -rf "$SIM/home/Documentos" "$SIM/home/.Trash" "$SIM/TCEE/temario"
  case "$preparar" in
    nada) grep -q "pdfium-mac-arm64.tgz" "$SIM/descargas.txt" 2>/dev/null || motivo="$motivo no descargó el paquete;" ;;
    sacado) [ -f "$SIM/descargas.txt" ] && motivo="$motivo descargó sin hacer falta;" ;;
  esac
  if [ -z "$motivo" ]; then echo "✔ $nombre"; else echo "✘ $nombre:$motivo"; sed 's/^/    /' "$SIM/salida.txt" | tail -12; MALOS=$((MALOS + 1)); fi
}

caso "todo bien (PDFium ya sacado)" 0 nueva con sacado
caso "todo bien con una petición de prueba fija de antes: ya no la hay (0.55)" 0 nueva con sacado SIM_PIDE_PRUEBA_FIJA=1
caso "solo el paquete de PDFium: lo saca" 0 nueva con paquete
caso "sin PDFium en el Mac: lo descarga" 0 nueva con nada
caso "paquete con la suma mal y sin red: sin PDFium" 0 nueva sin malo SIM_SIN_RED=1
caso "Mac sin chip de Apple: sin PDFium" 0 nueva sin sacado SIM_UNAME=x86_64 "SIM_ESPERA_MUPDF=no (este Mac no tiene chip de Apple"
caso "con PDFium no compila la app: sin PDFium" 0 nueva sin sacado SIM_FALLO_APP_CON_PDFIUM=1
caso "con PDFium fallan las pruebas: sin PDFium" 0 nueva sin sacado SIM_FALLO_PRUEBAS_CON_PDFIUM=1
caso "fallan las pruebas" 1 anterior - sacado SIM_FALLO_PRUEBAS=1
caso "no compilan las pruebas" 1 anterior - sacado SIM_FALLO_COMPILAR_PRUEBAS=1
caso "no compila la app" 1 anterior - sacado SIM_FALLO_APP=1
caso "0.57: MuPDF en C, probado igual que Python: aprobado" 0 nueva con sacado SIM_MESA=1 SIM_ESPERA_MUPDF=sí
caso "0.57: los dos caminos no salen iguales: sin aprobar (y fuera la de antes)" 0 nueva con sacado SIM_MESA=1 \
  SIM_DOS_CAMINOS_MAL=1 SIM_APROBADO_VIEJO=1 "SIM_ESPERA_MUPDF=no (los dos caminos no dan el mismo PDF"
caso "0.57: otra versión de PyMuPDF: sin aprobar" 0 nueva con sacado SIM_MESA=1 SIM_PYMUPDF=1.27.0 \
  "SIM_ESPERA_MUPDF=no (en ~/.tcee/mesa está PyMuPDF 1.27.0"
caso "0.57: la herramienta no compila: sin aprobar" 0 nueva con sacado SIM_MESA=1 SIM_FALLO_CLANG=1 \
  "SIM_ESPERA_MUPDF=no (la herramienta no compila"
caso "0.57: sin PDFium no hay con qué comparar el dibujo: sin aprobar" 0 nueva sin sacado SIM_MESA=1 \
  SIM_FALLO_APP_CON_PDFIUM=1 "SIM_ESPERA_MUPDF=no (sin el programa de las pruebas del visor"
caso "0.60.2: las copias de prueba de la Mesa, a la Papelera (y el original, no)" 0 nueva con sacado SIM_COPIAS=1
[ $MALOS = 0 ] && echo "Instalador: $TOTAL de $TOTAL" || echo "Instalador: $MALOS de $TOTAL casos fallan"
exit $MALOS
