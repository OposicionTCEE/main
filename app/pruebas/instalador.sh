#!/bin/bash
# Prueba de scripts/instalar_app.sh sin Mac (en la nube): un Mac simulado con comandos falsos (swiftc, xcrun, codesign…) y
# cuatro casos: todo bien; fallan las pruebas del visor; no compilan las pruebas; no compila la app. Comprueba el código de
# salida, si la app «anterior» sigue instalada y qué ficheros se pasan a swiftc (la app sin Pruebas/; las pruebas sin
# TCEE.swift). No compila Swift de verdad: eso solo se ve en el Mac (VISOR.md §8 y §11).
# Uso: bash app/pruebas/instalador.sh   (sale con 0 si todo está bien)

set -u
MAIN="$(cd "$(dirname "$0")/../.." && pwd)"
SIM="$(mktemp -d "${TMPDIR:-/tmp}/sim-instalador.XXXXXX")"
trap 'rm -rf "$SIM"' EXIT
mkdir -p "$SIM/bin" "$SIM/home" "$SIM/sdk/MacOSX.sdk" "$SIM/TCEE/main/scripts" "$SIM/TCEE/main/app"
cp -r "$MAIN/app/mac" "$SIM/TCEE/main/app/mac"
cp "$MAIN/scripts/instalar_app.sh" "$SIM/TCEE/main/scripts/"
printf '#!/bin/bash\necho "(instalar_mesa simulado)"\n' > "$SIM/TCEE/main/scripts/instalar_mesa.sh"

cat > "$SIM/bin/swiftc" <<EOF
#!/bin/bash
[ "\$1" = "--version" ] && { echo "Swift version 6.3 (simulado)"; exit 0; }
salida=""; prev=""; for a in "\$@"; do [ "\$prev" = "-o" ] && salida="\$a"; prev="\$a"; done
echo "\$*" >> "$SIM/llamadas.txt"
case "\$salida" in
  */pruebas-visor)
    [ -n "\${SIM_FALLO_COMPILAR_PRUEBAS:-}" ] && { echo "error: simulado"; exit 1; }
    printf '#!/bin/bash\necho "Pruebas del visor: 1 de 1 aciertan (simulado)"\n[ -n "\${SIM_FALLO_PRUEBAS:-}" ] && exit 1\nexit 0\n' > "\$salida"
    chmod +x "\$salida" ;;
  *) [ -n "\${SIM_FALLO_APP:-}" ] && { echo "error: simulado"; exit 1; }
     echo binario > "\$salida" ;;
esac
EOF
cat > "$SIM/bin/xcrun" <<EOF
#!/bin/bash
case "\$1" in --find) echo "$SIM/bin/swiftc" ;; --show-sdk-path) echo "$SIM/sdk/MacOSX.sdk" ;; --show-sdk-version) echo 26.0 ;; esac
EOF
printf '#!/bin/bash\necho /Library/Developer/CommandLineTools\n' > "$SIM/bin/xcode-select"
printf '#!/bin/bash\necho 26.5.2\n' > "$SIM/bin/sw_vers"
for c in plutil iconutil codesign pkill open; do printf '#!/bin/bash\nexit 0\n' > "$SIM/bin/$c"; done
printf '#!/bin/bash\nexit 1\n' > "$SIM/bin/pgrep"
chmod +x "$SIM/bin/"*

MALOS=0
caso() {   # caso NOMBRE SALIDA_ESPERADA APP_ESPERADA(nueva|anterior) [VAR=valor]
  local nombre="$1" esperada="$2" app="$3"; shift 3
  rm -rf "$SIM/home/Applications" "$SIM/llamadas.txt"
  mkdir -p "$SIM/home/Applications/TCEE.app"; echo anterior > "$SIM/home/Applications/TCEE.app/marca"
  env -i PATH="$SIM/bin:/usr/bin:/bin" HOME="$SIM/home" TMPDIR="$SIM" "$@" bash "$SIM/TCEE/main/scripts/instalar_app.sh" > "$SIM/salida.txt" 2>&1
  local codigo=$? quedo="nueva"
  [ -f "$SIM/home/Applications/TCEE.app/marca" ] && quedo="anterior"
  local bien=1
  [ "$codigo" = "$esperada" ] || bien=0
  [ "$quedo" = "$app" ] || bien=0
  # la app se compila sin app/mac/Pruebas; las pruebas, sin TCEE.swift
  if grep -q -- "-o .*/TCEE.app/Contents/MacOS/TCEE" "$SIM/llamadas.txt" && grep -- "-o .*/TCEE.app/Contents/MacOS/TCEE" "$SIM/llamadas.txt" | grep -q "/Pruebas/"; then bien=0; fi
  if grep -- "-o .*/pruebas-visor" "$SIM/llamadas.txt" 2>/dev/null | grep -q "TCEE.swift"; then bien=0; fi
  if [ $bien = 1 ]; then echo "✔ $nombre"; else echo "✘ $nombre: salida $codigo (esperada $esperada), app $quedo (esperada $app)"; sed 's/^/    /' "$SIM/salida.txt" | tail -8; MALOS=$((MALOS + 1)); fi
}

caso "todo bien" 0 nueva
caso "fallan las pruebas" 1 anterior SIM_FALLO_PRUEBAS=1
caso "no compilan las pruebas" 1 anterior SIM_FALLO_COMPILAR_PRUEBAS=1
caso "no compila la app" 1 anterior SIM_FALLO_APP=1
[ $MALOS = 0 ] && echo "Instalador: 4 de 4" || echo "Instalador: $MALOS casos fallan"
exit $MALOS
