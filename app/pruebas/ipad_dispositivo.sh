#!/bin/bash
# Prueba de scripts/instalar_ipad_dispositivo.sh (0.61, F6; main/VISOR.md §13) sin Mac (en la nube): un Mac simulado con Xcode
# y un iPad de mentira, con estado. devicectl (la lista de aparatos, instalar, los datos de la app —Documents y Library/Logs—,
# copiar a ellos y de ellos, abrir la app y la lista de procesos), xcodebuild (fabrica la app de la firma con su perfil y, la
# primera vez, la identidad del llavero), security (identidades, certificados y descifrar el perfil), openssl, defaults (las
# cuentas de Xcode), codesign, swiftc, curl, PlistBuddy, plutil, otool, uname… y un instalar_mupdf_ios.sh de mentira (el de
# verdad, en app/pruebas/mupdf_ios.sh). La pregunta de la descarga se contesta en una terminal de mentira (pty), o se corre sin
# terminal. Cada caso mira el código de salida, el registro, que nunca toca la app del Mac ni el simulador ni borra nada del
# iPad, qué se pasa a swiftc (el objetivo del iPad, su SDK, la lista de fuentes del simulador y lo de PDFium y MuPDF), qué se
# pide a xcodebuild, qué se firma y en qué orden y con qué derechos, el paquete instalado (Info.plist con el identificador del
# equipo, el perfil, PDFium con su Info.plist completo, las licencias), los PDF de sus Documentos (sin pisar los cambiados en
# la app) y lo que dice. Al final, lo fijo del repositorio: compilar() igual que el del simulador, pdfium.conf, Info.plist,
# las plantillas de app/ipad/firma (el proyecto se lee con un lector propio del formato de Xcode) y la tarea de VS Code.
# No compila Swift ni habla con un iPad de verdad: eso solo se ve en el Mac (VISOR.md §11 y §13).
# Uso: bash app/pruebas/ipad_dispositivo.sh   (sale con 0 si todo está bien)

set -u
MAIN="$(cd "$(dirname "$0")/../.." && pwd)"
SIM="$(mktemp -d "${TMPDIR:-/tmp}/sim-ipad-dispositivo.XXXXXX")"
trap 'rm -rf "$SIM"' EXIT
E="$SIM/estado"
mkdir -p "$SIM/bin" "$SIM/home" "$SIM/sdk/iPhoneOS.sdk" "$SIM/sdk/iPhoneSimulator.sdk" "$SIM/TCEE/main/scripts" "$SIM/TCEE/main/app/mac"
cp -r "$MAIN/app/mac/Visor" "$SIM/TCEE/main/app/mac/Visor"
cp "$MAIN/app/mac/VERSION" "$MAIN/app/mac/pdfium.conf" "$SIM/TCEE/main/app/mac/"
cp -r "$MAIN/app/ipad" "$SIM/TCEE/main/app/ipad"
cp -r "$MAIN/app/mac/MuPDF" "$SIM/TCEE/main/app/mac/MuPDF"
cp "$MAIN/scripts/instalar_ipad_dispositivo.sh" "$SIM/TCEE/main/scripts/"
GUION="$SIM/TCEE/main/scripts/instalar_ipad_dispositivo.sh"
REG="$SIM/TCEE/main/app/.ipad-dispositivo.log"
VERSION="$(tr -d '[:space:]' < "$MAIN/app/mac/VERSION")"
NUCLEO="$(grep -v '^#' "$MAIN/app/ipad/nucleo.txt" | tr -d ' ' | grep -v '^$')"
MUPDF_VERSION_IPAD="$(. "$MAIN/app/ipad/mupdf.conf"; echo "$MUPDF_VERSION")"

# El MuPDF del iPad, de mentira: para el dispositivo (o el simulador) deja sus ficheros donde los deja el de verdad, o que no
cat > "$SIM/TCEE/main/scripts/instalar_mupdf_ios.sh" <<FALSO
#!/bin/bash
echo "instalar_mupdf_ios \$*" >> "$SIM/llamadas.txt"
. "\$(dirname "\$0")/../app/ipad/mupdf.conf"
if [ "\${SIM_MUPDF:-si}" = "no" ]; then
  echo "MuPDF del iPad: no (simulado: no se pudo). La app del iPad se fabrica sin guardar las marcas en el PDF."
  exit 0
fi
cual="simulador"; para="el simulador"; [ "\${2:-}" = "dispositivo" ] && { cual="dispositivo"; para="el iPad"; }
D="\${TCEE_MUPDF_IOS_DIR:-\$HOME/.tcee/mupdf-ios}/\$MUPDF_VERSION/\$cual"
mkdir -p "\$D"
for f in guardar.o libmupdf.a libmupdf-third.a COPYING; do echo "\$f falso (\$cual)" > "\$D/\$f"; done
echo "MuPDF del iPad: sí (MuPDF \$MUPDF_VERSION desde sus fuentes, para \$para; \$D)"
FALSO
chmod +x "$SIM/TCEE/main/scripts/instalar_mupdf_ios.sh"

# Los paquetes de PDFium del iPad, falsos: con el marco (con un Info.plist que solo dice su programa) o con la biblioteca suelta
hacer_paquete() {   # hacer_paquete CARPETA TIPO PAQUETE
  local P="$1"
  mkdir -p "$P/include" "$P/licenses"
  if [ "$2" = "marco" ]; then
    mkdir -p "$P/lib/pdfium.framework"
    echo "biblioteca falsa del iPad (marco)" > "$P/lib/pdfium.framework/pdfium"
    printf '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0"><dict><key>CFBundleExecutable</key><string>pdfium</string></dict></plist>\n' \
      > "$P/lib/pdfium.framework/Info.plist"
  else
    mkdir -p "$P/lib"
    echo "biblioteca falsa del iPad (dylib)" > "$P/lib/libpdfium.dylib"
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
DIRPDF="$SIM/home/.tcee/pdfium/${PDFIUM_VERSION//\//-}-ios-device-arm64"
poner_conf() {      # poner_conf TIPO [buena|mala]: el pdfium.conf del Mac simulado, con el tamaño y la suma del paquete falso
  local paquete="$SIM/paquete-$1.tgz" b fija=""
  b="$SIM/p-marco/lib/pdfium.framework/pdfium"; [ "$1" = "dylib" ] && b="$SIM/p-dylib/lib/libpdfium.dylib"
  [ "${2:-}" = "buena" ] && fija="$(sha256sum "$b" | cut -d' ' -f1)"
  [ "${2:-}" = "mala" ] && fija="$(printf '%064d' 0)"
  sed -e "s|^PDFIUM_SHA256_IPAD=.*|PDFIUM_SHA256_IPAD=\"$(sha256sum "$paquete" | cut -d' ' -f1)\"|" \
      -e "s|^PDFIUM_BYTES_IPAD=.*|PDFIUM_BYTES_IPAD=$(wc -c < "$paquete" | tr -d ' ')|" \
      -e "s|^PDFIUM_SHA256_BIBLIOTECA_IPAD=.*|PDFIUM_SHA256_BIBLIOTECA_IPAD=\"$fija\"|" \
      "$SIM/pdfium.conf.original" > "$CONF"
  cp "$paquete" "$SIM/paquete-actual.tgz"
}

# Los aparatos que ve devicectl (jsonVersion 2): el iPad A (por cable), un iPhone y, en «dos», el iPad B (por wifi)
UDID_A="00008112-000A1B2C3D4E5F60"; IDENT_A="AAAAAAAA-1111-2222-3333-00000000000A"
UDID_B="00008112-000B1B2C3D4E5F61"; IDENT_B="BBBBBBBB-1111-2222-3333-00000000000B"
cat > "$SIM/aparatos.py" <<'PYAPARATOS'
import copy, json, sys
def ipad(ident, udid, nombre, transporte, tunel):
    return {'identifier': ident, 'visibilityClass': 'default',
            'hardwareProperties': {'deviceType': 'iPad', 'marketingName': 'iPad Pro 13-inch (M4)', 'productType': 'iPad16,6',
                                   'platform': 'iOS', 'reality': 'physical', 'udid': udid, 'ecid': 1234567},
            'deviceProperties': {'name': nombre, 'osVersionNumber': '26.2', 'developerModeStatus': 'enabled',
                                 'ddiServicesAvailable': True, 'bootState': 'booted'},
            'connectionProperties': {'pairingState': 'paired', 'tunnelState': tunel, 'transportType': transporte}}
A = ipad(sys.argv[2], sys.argv[3], 'iPad de Usuaria', 'wired', 'disconnected')
B = ipad(sys.argv[4], sys.argv[5], 'iPad de casa', 'localNetwork', 'connected')
TELEFONO = {'identifier': 'CCCCCCCC-1111-2222-3333-00000000000C',
            'hardwareProperties': {'deviceType': 'iPhone', 'marketingName': 'iPhone 17 Pro', 'platform': 'iOS',
                                   'reality': 'physical', 'udid': '00008140-000C'},
            'deviceProperties': {'name': 'iPhone de prueba', 'developerModeStatus': 'enabled'},
            'connectionProperties': {'pairingState': 'paired', 'tunnelState': 'disconnected', 'transportType': 'wired'}}
escenario = sys.argv[1]
if escenario == 'basura':
    print('{esto no es JSON')
    sys.exit(0)
a = copy.deepcopy(A)
if escenario == 'wifi':
    a['connectionProperties']['transportType'] = 'localNetwork'
elif escenario == 'no-emparejado':
    a['connectionProperties']['pairingState'] = 'unpaired'
    del a['deviceProperties']['developerModeStatus']
elif escenario == 'modo-apagado':
    a['deviceProperties']['developerModeStatus'] = 'disabled'
elif escenario == 'inalcanzable':
    a['connectionProperties'] = {'pairingState': 'paired', 'tunnelState': 'unavailable'}
lista = {'normal': [a, TELEFONO], 'wifi': [a], 'sin-ipad': [TELEFONO], 'vacio': [], 'no-emparejado': [a],
         'modo-apagado': [a], 'inalcanzable': [a], 'dos': [a, B]}[escenario]
print(json.dumps({'info': {'commandType': 'devicectl.list.devices', 'jsonVersion': 2, 'outcome': 'success'},
                  'result': {'devices': lista}}, indent=1))
PYAPARATOS

# El perfil falso (lo hace el xcodebuild de mentira y, para «el de la otra vez», la prueba): un plist sin cifrar, que el
# security de mentira «descifra» tal cual. Su certificado, unos bytes con el equipo; su huella, la de la identidad del llavero.
cat > "$SIM/perfil_falso.py" <<'PYPERFIL'
import datetime, hashlib, plistlib, sys
def certificado(equipo):
    return ('certificado falso de ' + equipo).encode()
def huella(equipo):
    return hashlib.sha1(certificado(equipo)).hexdigest().upper()
def perfil(equipo, ident, udid, dias=7, con_ipad=True):
    ahora = datetime.datetime.now(datetime.timezone.utc).replace(microsecond=0, tzinfo=None)
    return {'AppIDName': 'XC ' + ident.replace('.', ' '), 'ApplicationIdentifierPrefix': [equipo], 'CreationDate': ahora,
            'DeveloperCertificates': [certificado(equipo)],
            'Entitlements': {'application-identifier': equipo + '.' + ident, 'com.apple.developer.team-identifier': equipo,
                             'get-task-allow': True, 'keychain-access-groups': [equipo + '.*']},
            'ExpirationDate': ahora + datetime.timedelta(days=dias), 'Name': 'iOS Team Provisioning Profile: ' + ident,
            'ProvisionedDevices': [udid] if con_ipad else ['00008000-OTRO-IPAD'], 'TeamIdentifier': [equipo],
            'TeamName': 'Usuaria Ejemplo', 'TimeToLive': dias, 'UUID': '11111111-2222-3333-4444-555555555555', 'Version': 1}
if __name__ == '__main__':
    if sys.argv[1] == 'huella':
        print(huella(sys.argv[2]))
    else:
        salida, equipo, ident, udid, dias = sys.argv[1:6]
        with open(salida, 'wb') as f:
            plistlib.dump(perfil(equipo, ident, udid, int(dias), len(sys.argv) < 7), f, fmt=plistlib.FMT_XML)
PYPERFIL

# Las órdenes de mentira
cat > "$SIM/bin/xcrun" <<FALSO
#!/bin/bash
echo "xcrun \$*" >> "$SIM/llamadas.txt"
if [ "\$1" = "--sdk" ]; then
  sdk="\$2"; shift 2
  if [ -n "\${SIM_SIN_SDK:-}" ] && [ ! -d "\${DEVELOPER_DIR:-/no-existe}" ]; then
    echo "xcrun: error: SDK \"\$sdk\" cannot be located" >&2; exit 1
  fi
  [ -n "\${SIM_LICENCIA:-}" ] && { echo "You have not agreed to the Xcode license agreements. Please run 'sudo xcodebuild -license'." >&2; exit 69; }
  case "\$1" in
    --show-sdk-path) [ "\$sdk" = "iphoneos" ] && echo "$SIM/sdk/iPhoneOS.sdk" || echo "$SIM/sdk/iPhoneSimulator.sdk" ;;
    --show-sdk-version) echo "27.3" ;;
    --find) echo "$SIM/bin/\$2" ;;
  esac
  exit 0
fi
case "\$1" in
  --find)
    if [ "\$2" = "devicectl" ] && [ -n "\${SIM_SIN_DEVICECTL:-}" ]; then
      echo "xcrun: error: unable to find utility \"devicectl\", not a developer tool or in PATH" >&2; exit 72
    fi
    echo "$SIM/bin/\$2" ;;
  devicectl) shift; exec "$SIM/bin/devicectl" "\$@" ;;
esac
exit 0
FALSO

cat > "$SIM/bin/devicectl" <<'PYFALSO'
#!/usr/bin/env python3
# devicectl de mentira, con estado en estado/: la app instalada (instalada/TCEE.app e instalada-id), sus datos
# (contenedor/<identificador>/) y si está abierta (proceso)
import json, os, plistlib, shutil, sys
SIM = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
E = os.path.join(SIM, 'estado')
args = sys.argv[1:]
with open(os.path.join(SIM, 'llamadas.txt'), 'a') as f:
    f.write('devicectl ' + ' '.join(args) + '\n')
env = os.environ.get

def opcion(nombre):
    if nombre in args:
        i = args.index(nombre)
        return args[i + 1] if i + 1 < len(args) else ''
    return None

def json_salida(datos):
    j = opcion('--json-output')
    if j:
        with open(j, 'w') as f:
            json.dump(datos, f, indent=1)

def error(texto, codigo=1, con_json=True):
    sys.stderr.write(texto + '\n')
    if con_json:
        json_salida({'info': {'outcome': 'failed'}, 'error': {'userInfo': {'NSLocalizedDescription': texto}}})
    sys.exit(codigo)

def instalada():
    try:
        with open(os.path.join(E, 'instalada-id')) as f:
            return f.read().strip()
    except OSError:
        return None

def datos_app(ident):
    return os.path.join(E, 'contenedor', ident)

def usuario():
    if env('SIM_SOLO_USERNAME') and '--user' in args:
        error("Error: Unknown option '--user'", 64, False)
    if env('SIM_OPCIONES_MEZCLADAS'):
        # como el Xcode 27.3 del usuario [Probable]: listar quiere --username; copiar no lo entiende
        if args[:3] == ['device', 'info', 'files'] and '--user' in args:
            error("Error: Unknown option '--user'", 64, False)
        if args[:2] == ['device', 'copy'] and '--username' in args:
            error("Error: Unknown option '--username'\nUsage: devicectl device copy %s [<options>] --device <uuid|ecid|"
                  "serial_number|udid|name|dns_name> --source <source> ... --domain-type <domain-type>" % args[2], 64, False)
    u = opcion('--user') or opcion('--username')
    if u is not None and u != 'mobile':
        error('ERROR: usuario raro: ' + u)

def de_la_app():
    ident = opcion('--domain-identifier')
    if opcion('--domain-type') != 'appDataContainer' or ident != instalada():
        error('ERROR: The specified app is not installed on the device (%s).' % ident)
    return ident

if args[:2] == ['list', 'devices']:
    if env('SIM_DEVICECTL_ROTO'):
        error('ERROR: CoreDeviceService was unable to locate a device. (simulado)')
    j = opcion('--json-output')
    if j:
        shutil.copyfile(os.path.join(E, 'aparatos.json'), j)    # tal cual, aunque no se entienda
    print('Devices: (la lista, en el JSON)')
elif args[:2] == ['manage', 'pair']:
    # SIM_EMPAREJAR: roto (el iPad no se deja) o sin-device (este devicectl no entiende --device al emparejar);
    # SIM_MODO_TRAS_EMPAREJAR: el Modo de desarrollador que enseña después (enabled si no se dice)
    modo = env('SIM_EMPAREJAR') or ''
    if modo == 'sin-device' and '--device' in args:
        error("Error: Unknown option '--device'\nUsage: devicectl manage pair [<options>]", 64, False)
    if modo == 'roto':
        error('ERROR: Pairing with the device failed. (simulado)', 1, False)
    ruta = os.path.join(E, 'aparatos.json')
    with open(ruta) as f:
        datos = json.load(f)
    quien = opcion('--device')
    for d in datos['result']['devices']:
        hw = d.get('hardwareProperties', {})
        if hw.get('deviceType') == 'iPad' and quien in (None, d.get('identifier'), hw.get('udid')):
            d['connectionProperties']['pairingState'] = 'paired'
            d['deviceProperties']['developerModeStatus'] = env('SIM_MODO_TRAS_EMPAREJAR') or 'enabled'
    with open(ruta, 'w') as f:
        json.dump(datos, f, indent=1)
    print('Paired with the device. (simulado)')
elif args[:3] == ['device', 'install', 'app']:
    ruta = args[-1]
    modo = env('SIM_INSTALAR') or ''
    if modo == 'apps':
        error('ERROR: Failed to install the app on the device. (com.apple.dt.CoreDeviceError error 3002.)\n'
              '    NSLocalizedFailureReason = This app cannot be installed because the maximum number of apps for free '
              'development profiles has been reached.')
    if modo == 'roto':
        error('ERROR: Failed to install the app on the device. (com.apple.dt.CoreDeviceError error 3002.) simulado')
    with open(os.path.join(ruta, 'Info.plist'), 'rb') as f:
        ident = plistlib.load(f)['CFBundleIdentifier']
    destino = os.path.join(E, 'instalada')
    if os.path.isdir(destino):
        shutil.rmtree(destino)
    os.makedirs(destino)
    shutil.copytree(ruta, os.path.join(destino, 'TCEE.app'))
    with open(os.path.join(E, 'instalada-id'), 'w') as f:
        f.write(ident)
    for d in ('Documents', 'Library/Preferences', 'tmp'):
        os.makedirs(os.path.join(datos_app(ident), d), exist_ok=True)
    print('App installed:\n • bundleID: ' + ident)
    json_salida({'info': {'outcome': 'success'}, 'result': {'installedApplications': [{'bundleID': ident}]}})
elif args[:3] == ['device', 'info', 'files']:
    usuario()
    if env('SIM_SIN_SUBDIRECTORIO') and '--subdirectory' in args:
        error("Error: Unknown option '--subdirectory'", 64, False)
    if env('SIM_INFO_FILES_ROTO'):
        error('ERROR: The operation couldn’t be completed. (simulado)')
    raiz = datos_app(de_la_app())
    sub = opcion('--subdirectory')
    base = os.path.join(raiz, sub) if sub else raiz
    if not os.path.isdir(base):
        error('ERROR: No such file or directory (%s)' % sub)
    lista = []
    for d, carpetas, nombres in os.walk(base):
        for n in sorted(carpetas) + sorted(nombres):
            p = os.path.join(d, n)
            e = {'relativePath': os.path.relpath(p, base) + ('/' if os.path.isdir(p) else ''), 'name': n}
            if os.path.isfile(p):
                e['fileSize'] = os.path.getsize(p)
            lista.append(e)
    json_salida({'info': {'outcome': 'success'}, 'result': {'files': lista}})
    for e in lista:
        print(e['relativePath'])
elif args[:3] in (['device', 'copy', 'to'], ['device', 'copy', 'from']):
    usuario()
    raiz = datos_app(de_la_app())
    fuente, destino = opcion('--source'), opcion('--destination')
    if args[2] == 'to':
        if env('SIM_COPIAR_ROTO'):
            error('ERROR: The file couldn’t be saved. (simulado)')
        d = os.path.join(raiz, destino)
        os.makedirs(os.path.dirname(d), exist_ok=True)
        shutil.copyfile(fuente, d)
    else:
        if env('SIM_LEER_ROTO'):
            error('ERROR: Operation not permitted (simulado)')
        o = os.path.join(raiz, fuente)
        if not os.path.isfile(o):
            error('ERROR: The file “%s” couldn’t be opened because there is no such file. (NSCocoaErrorDomain error 260.)'
                  % os.path.basename(fuente))
        os.makedirs(os.path.dirname(destino) or '.', exist_ok=True)
        shutil.copyfile(o, destino)
    json_salida({'info': {'outcome': 'success'}, 'result': {}})
elif args[:3] == ['device', 'process', 'launch']:
    ident = args[-1]
    entorno = opcion('--environment-variables')
    modo = env('SIM_LANZAR') or ''
    if modo == 'sin-entorno' and entorno is not None:
        error("Error: Unknown option '--environment-variables'", 64, False)
    if ident != instalada():
        error('ERROR: The application failed to launch. No app with bundle identifier ' + ident)
    with open(os.path.join(SIM, 'llamadas.txt'), 'a') as f:
        f.write('lanzar %s entorno=%s terminar=%s\n' % (ident, entorno or '-', '--terminate-existing' in args))
    if modo == 'confiar':
        error('ERROR: The application failed to launch. (com.apple.dt.CoreDeviceError error 10002.)\n'
              '    NSLocalizedFailureReason = The request to open "%s" failed.\n'
              '    NSLocalizedDescription = Unable to launch %s because it has an invalid code signature, inadequate '
              'entitlements or its profile has not been explicitly trusted by the user.\n'
              '    BSErrorCodeDescription = Security' % (ident, ident))
    if modo == 'bloqueado':
        error('ERROR: The application failed to launch. (com.apple.dt.CoreDeviceError error 10002.)\n'
              '    NSLocalizedFailureReason = The request to open "%s" failed.\n'
              '    NSLocalizedDescription = Unable to launch %s because the device was not, or could not be, unlocked.\n'
              '    BSErrorCodeDescription = Locked' % (ident, ident))
    with open(os.path.join(E, 'instalada', 'TCEE.app', 'Info.plist'), 'rb') as f:
        info = plistlib.load(f)
    logs = os.path.join(datos_app(ident), 'Library', 'Logs')
    os.makedirs(logs, exist_ok=True)
    with open(os.path.join(logs, 'ipad.log'), 'a') as f:
        f.write('2026-12-24 03:00:00.000 app abre: TCEE %s para iPad, iPadOS 26.2; PDFium %s; MuPDF 1.26.10\n'
                % (info['CFBundleShortVersionString'], info.get('TCEEPDFium')))
    vivo = os.path.join(E, 'proceso')
    if modo == 'cae':
        with open(os.path.join(logs, 'ipad-fallos.log'), 'a') as f:
            f.write('Fatal error: simulado al abrirse\n')
        if os.path.exists(vivo):
            os.remove(vivo)
    else:
        with open(vivo, 'w') as f:
            f.write('4242')
    print('Launched application with %s bundle identifier.' % ident)
    json_salida({'info': {'outcome': 'success'}, 'result': {'process': {'processIdentifier': 4242}}})
elif args[:3] == ['device', 'info', 'processes']:
    if env('SIM_PROCESOS_ROTO'):
        error('ERROR: simulado')
    procesos = [{'processIdentifier': 50, 'executable': 'file:///usr/libexec/backboardd'}]
    if os.path.exists(os.path.join(E, 'proceso')):
        procesos.append({'processIdentifier': 4242,
                         'executable': 'file:///private/var/containers/Bundle/Application/X/TCEE.app/TCEE'})
    json_salida({'info': {'outcome': 'success'}, 'result': {'runningProcesses': procesos}})
else:
    error('devicectl de mentira: no sé hacer «%s»' % ' '.join(args), 64, False)
PYFALSO

cat > "$SIM/bin/xcodebuild" <<'PYFALSO'
#!/usr/bin/env python3
# xcodebuild de mentira: fabrica la app de la firma con su perfil y, si aún no está, la identidad «Apple Development» del
# llavero (como Xcode la primera vez). SIM_XCODEBUILD: cuenta, red, roto, sin-destino o sin-perfil-ipad
import os, plistlib, sys
SIM = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
E = os.path.join(SIM, 'estado')
sys.path.insert(0, SIM)
import perfil_falso
args = sys.argv[1:]
with open(os.path.join(SIM, 'llamadas.txt'), 'a') as f:
    f.write('xcodebuild ' + ' '.join(args) + '\n')
if args == ['-version']:
    print('Xcode 26.2\nBuild version 17C52' if os.environ.get('SIM_XCODE_26') else 'Xcode 27.3\nBuild version 27C5555')
    sys.exit(0)
def valor(n):
    return args[args.index(n) + 1] if n in args else None
proyecto, esquema, destino, derivados = valor('-project'), valor('-scheme'), valor('-destination'), valor('-derivedDataPath')
ajustes = dict(a.split('=', 1) for a in args if '=' in a and not a.startswith('-') and a[0].isupper())
if not proyecto or not os.path.isfile(os.path.join(proyecto, 'project.pbxproj')) or not os.path.isfile(
        os.path.join(proyecto, 'xcshareddata', 'xcschemes', '%s.xcscheme' % esquema)):
    print('xcodebuild: error: The project does not contain a scheme named "%s".' % esquema)
    sys.exit(65)
modo = os.environ.get('SIM_XCODEBUILD', '')
objetivo = " (in target 'TCEEFirma' from project 'TCEEFirma')"
if modo == 'cuenta':
    print('error: No Accounts: Add a new account in Accounts settings.' + objetivo)
    print('error: No profiles for \'%s\' were found' % ajustes.get('PRODUCT_BUNDLE_IDENTIFIER') + objetivo)
    print('** BUILD FAILED **')
    sys.exit(65)
if modo == 'red':
    print('error: Communication with Apple failed: The Internet connection appears to be offline.' + objetivo)
    print('** BUILD FAILED **')
    sys.exit(65)
if modo == 'llavero':
    print('error: errSecInternalComponent' + objetivo)
    print('** BUILD FAILED **')
    sys.exit(65)
if modo == 'roto':
    print('error: simulado: algo que nadie espera' + objetivo)
    print('** BUILD FAILED **')
    sys.exit(65)
if modo == 'sin-destino' and destino.startswith('id='):
    print('xcodebuild: error: Unable to find a destination matching the provided destination specifier:\n\t\t{ %s }' % destino)
    sys.exit(70)
equipo, ident = ajustes.get('DEVELOPMENT_TEAM'), ajustes.get('PRODUCT_BUNDLE_IDENTIFIER')
if not equipo:
    print('error: Signing for "TCEEFirma" requires a development team.' + objetivo)
    sys.exit(65)
udid = destino[3:] if destino.startswith('id=') else open(os.path.join(E, 'udid')).read().strip()
app = os.path.join(derivados, 'Build', 'Products', 'Debug-iphoneos', 'TCEEFirma.app')
os.makedirs(app, exist_ok=True)
with open(os.path.join(app, 'TCEEFirma'), 'w') as f:
    f.write('binario')
with open(os.path.join(app, 'Info.plist'), 'wb') as f:
    plistlib.dump({'CFBundleIdentifier': ident, 'CFBundleExecutable': 'TCEEFirma'}, f, fmt=plistlib.FMT_BINARY)
with open(os.path.join(app, 'embedded.mobileprovision'), 'wb') as f:
    plistlib.dump(perfil_falso.perfil(equipo, ident, udid, 7, modo != 'sin-perfil-ipad'), f, fmt=plistlib.FMT_XML)
nombre = 'Apple Development: usuaria@example.com (PERSONA123)'
linea = '  1) %s "%s"' % (perfil_falso.huella(equipo), nombre)
ids = os.path.join(E, 'identidades.txt')
if linea not in (open(ids).read().splitlines() if os.path.exists(ids) else []):
    with open(ids, 'a') as f:
        f.write(linea + '\n')
    with open(os.path.join(E, 'sujetos.txt'), 'a') as f:
        f.write('%s\t/UID=PERSONA123/CN=%s/OU=%s/O=Usuaria Ejemplo/C=ES\n' % (nombre, nombre, equipo))
print('** BUILD SUCCEEDED **')
PYFALSO

cat > "$SIM/bin/security" <<'PYFALSO'
#!/usr/bin/env python3
import os, sys
SIM = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
E = os.path.join(SIM, 'estado')
args = sys.argv[1:]
with open(os.path.join(SIM, 'llamadas.txt'), 'a') as f:
    f.write('security ' + ' '.join(args) + '\n')
def leer(n):
    p = os.path.join(E, n)
    return open(p).read().splitlines() if os.path.exists(p) else []
if args[0] == 'find-identity':
    ids = leer('identidades.txt')
    for l in ids:
        print(l)
    print('     %d valid identities found' % len(ids))
elif args[0] == 'find-certificate':
    nombre = args[args.index('-c') + 1]
    for l in leer('sujetos.txt'):
        n, s = l.split('\t', 1)
        if nombre in n:
            print('-----BEGIN CERTIFICATE-----\nSUJETO %s\n-----END CERTIFICATE-----' % s)
            break
    else:
        sys.stderr.write('security: SecKeychainSearchCopyNext: The specified item could not be found in the keychain.\n')
        sys.exit(44)
elif args[0] == 'cms':
    if os.environ.get('SIM_CMS_ROTO'):
        sys.stderr.write('security: failed to decode message\n')
        sys.exit(1)
    sys.stdout.buffer.write(open(args[args.index('-i') + 1], 'rb').read())
PYFALSO

# openssl: como el LibreSSL del Mac («subject= /UID=…/CN=…/OU=…») o, con SIM_OPENSSL3, como OpenSSL 3 («UID = …, CN = …»)
cat > "$SIM/bin/openssl" <<'PYFALSO'
#!/usr/bin/env python3
import os, sys
for l in sys.stdin.read().splitlines():
    if l.startswith('SUJETO '):
        s = l[7:]
        if os.environ.get('SIM_OPENSSL3'):
            print('subject=' + ', '.join(p.replace('=', ' = ', 1) for p in s.strip('/').split('/')))
        else:
            print('subject= ' + s)
        sys.exit(0)
sys.stderr.write('unable to load certificate\n')
sys.exit(1)
PYFALSO

cat > "$SIM/bin/defaults" <<FALSO
#!/bin/bash
echo "defaults \$*" >> "$SIM/llamadas.txt"
if [ "\$1" = "export" ] && [ "\$2" = "com.apple.dt.Xcode" ] && [ -f "$E/xcode.plist" ]; then cp "$E/xcode.plist" "\$3"; exit 0; fi
echo "Domain \$2 does not exist" >&2
exit 1
FALSO

cat > "$SIM/bin/codesign" <<FALSO
#!/bin/bash
echo "codesign \$*" >> "$SIM/llamadas.txt"
[ "\$1" = "--verify" ] && exit 0
[ -n "\${SIM_FALLO_FIRMA:-}" ] && { echo "error: The specified item could not be found in the keychain." >&2; exit 1; }
ultimo=""; prev=""
for a in "\$@"; do
  if [ "\$a" = "--generate-entitlement-der" ] && [ -n "\${SIM_SIN_DER:-}" ]; then
    echo "codesign: unrecognized option \\\`--generate-entitlement-der'" >&2; exit 1
  fi
  [ "\$prev" = "--entitlements" ] && cp "\$a" "$SIM/derechos-firmados.plist"
  prev="\$a"; ultimo="\$a"
done
[ -d "\$ultimo" ] && mkdir -p "\$ultimo/_CodeSignature" && echo firmado > "\$ultimo/_CodeSignature/CodeResources"
exit 0
FALSO

cat > "$SIM/bin/swiftc" <<FALSO
#!/bin/bash
[ "\$1" = "--version" ] && { echo "Apple Swift version 6.4.4 (simulado)"; exit 0; }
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
[ -n "\$mapa" ] && cp "\$mapa" "$SIM/mapa.txt"
[ -n "\${SIM_FALLO_SWIFT:-}" ] && { echo "AppTCEE.swift:1:1: error: simulado"; exit 1; }
[ -n "\$con_mupdf" ] && [ -n "\${SIM_FALLO_CON_MUPDF:-}" ] && { echo "ld: error: simulado con MuPDF"; exit 1; }
echo binario > "\$salida"
FALSO

cat > "$SIM/bin/plutil" <<'PYFALSO'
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
PYFALSO

# PlistBuddy: -c «Print :A:B», «Set :A valor» y «Add :A tipo [valor]» (varios -c seguidos), -x para el plist de lo impreso
cat > "$SIM/bin/PlistBuddy" <<'PYFALSO'
#!/usr/bin/env python3
import os, plistlib, sys
a = sys.argv[1:]
xml = False
if a and a[0] == '-x':
    xml, a = True, a[1:]
ordenes = []
while a and a[0] == '-c':
    ordenes.append(a[1])
    a = a[2:]
ruta = a[0]
with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'llamadas.txt'), 'a') as f:
    f.write('PlistBuddy %s %s\n' % (' | '.join(ordenes), ruta))
crudo = open(ruta, 'rb').read()
binario = crudo[:6] == b'bplist'
d = plistlib.loads(crudo)
def ir(x, camino):
    for p in camino:
        x = x[int(p)] if isinstance(x, list) else x[p]
    return x
cambiado = False
for o in ordenes:
    verbo, resto = o.split(' ', 1)
    clave, _, valor = resto.partition(' ')
    camino = [p for p in clave.split(':') if p]
    try:
        if verbo == 'Print':
            v = ir(d, camino)
            if xml:
                sys.stdout.buffer.write(plistlib.dumps(v, fmt=plistlib.FMT_XML))
            else:
                print(v)
        elif verbo == 'Set':
            ir(d, camino[:-1])[camino[-1]] = valor
            cambiado = True
        elif verbo == 'Add':
            tipo, _, v = valor.partition(' ')
            nuevo = {'string': v, 'array': [], 'dict': {}, 'bool': v.lower() in ('true', 'yes', '1')}[tipo]
            padre = ir(d, camino[:-1])
            if isinstance(padre, list):
                padre.insert(int(camino[-1]), nuevo)
            else:
                if camino[-1] in padre:
                    print('Add: ":%s" Entry Already Exists' % clave.strip(':'))
                    sys.exit(1)
                padre[camino[-1]] = nuevo
            cambiado = True
    except (KeyError, IndexError):
        print('%s: Entry, "%s", Does Not Exist' % (verbo, clave))
        sys.exit(1)
if cambiado:
    with open(ruta, 'wb') as f:
        plistlib.dump(d, f, fmt=plistlib.FMT_BINARY if binario else plistlib.FMT_XML)
PYFALSO

cat > "$SIM/bin/otool" <<FALSO
#!/bin/bash
echo "otool \$*" >> "$SIM/llamadas.txt"
case "\$1" in
  -D) echo "\$2:"
      if [ -n "\${SIM_OTRO_ID:-}" ]; then echo "./libpdfium.dylib"
      else case "\$2" in *libpdfium.dylib) echo "@rpath/libpdfium.dylib" ;; *) echo "@rpath/pdfium.framework/pdfium" ;; esac; fi ;;
  -l) printf 'Load command 9\n      cmd LC_BUILD_VERSION\n  cmdsize 32\n platform 2\n    minos 16.0\n      sdk 26.0\n   ntools 1\n' ;;
esac
FALSO
cat > "$SIM/bin/curl" <<FALSO
#!/bin/bash
echo "curl \$*" >> "$SIM/descargas.txt"
[ -n "\${SIM_SIN_RED:-}" ] && exit 6
salida=""; prev=""; for a in "\$@"; do [ "\$prev" = "-o" ] && salida="\$a"; prev="\$a"; done
if [ -n "\${SIM_PAQUETE_MALO:-}" ]; then cp "$SIM/paquete-malo.tgz" "\$salida"; else cp "$SIM/paquete-actual.tgz" "\$salida"; fi
FALSO
cat > "$SIM/bin/uname" <<'FALSO'
#!/bin/bash
[ "${1:-}" = "-m" ] && { echo "${SIM_UNAME:-arm64}"; exit 0; }
/bin/uname "$@"
FALSO
cat > "$SIM/bin/xcode-select" <<'FALSO'
#!/bin/bash
[ -n "${SIM_SIN_HERRAMIENTAS:-}" ] && { echo "xcode-select: error: unable to get active developer directory" >&2; exit 2; }
echo "/Library/Developer/CommandLineTools"
FALSO
printf '#!/bin/bash\necho 26.5.2\n' > "$SIM/bin/sw_vers"
printf '#!/bin/bash\necho "install_name_tool $*" >> "%s/llamadas.txt"\nexit 0\n' "$SIM" > "$SIM/bin/install_name_tool"
printf '#!/bin/bash\nexit 0\n' > "$SIM/bin/xattr"
chmod +x "$SIM/bin/"*

# Una terminal de mentira: corre la orden en un pty y, cuando pregunta («… pulsa Intro:»), escribe la respuesta
cat > "$SIM/terminal.py" <<'PYTERMINAL'
import os, pty, select, sys, time
respuesta, salida, orden = sys.argv[1], sys.argv[2], sys.argv[3:]
pid, fd = pty.fork()
if pid == 0:
    try:
        os.execvp(orden[0], orden)
    finally:
        os._exit(127)
datos, escrito, fin = b'', False, time.time() + 120
while True:
    if time.time() > fin:
        os.kill(pid, 9)
        break
    try:
        listos, _, _ = select.select([fd], [], [], 0.2)
    except (OSError, ValueError):
        break
    if fd in listos:
        try:
            trozo = os.read(fd, 65536)
        except OSError:
            break
        if not trozo:
            break
        datos += trozo
        if not escrito and 'pulsa Intro:'.encode() in datos:
            os.write(fd, (respuesta + '\n').encode())
            escrito = True
_, estado = os.waitpid(pid, 0)
with open(salida, 'wb') as f:
    f.write(datos.replace(b'\r\n', b'\n'))
sys.exit(os.waitstatus_to_exitcode(estado))
PYTERMINAL

# Las cuentas de Xcode (como las guarda en sus preferencias: IDEProvisioningTeams) y la identidad del llavero
EQUIPO_PERSONAL="ABCDE12345"
EQUIPO_PAGO="PAGO123456"
xcode_plist() {   # xcode_plist dos|personal|pago|dato|sin-equipo
  python3 - "$E/xcode.plist" "$1" "$EQUIPO_PERSONAL" "$EQUIPO_PAGO" <<'PYXCODE'
import plistlib, sys
ruta, cual, personal, pago = sys.argv[1:5]
p = {'isFreeProvisioningTeam': True, 'teamID': personal, 'teamName': 'Usuaria Ejemplo (Personal Team)', 'teamType': 'Personal Team'}
q = {'isFreeProvisioningTeam': False, 'teamID': pago, 'teamName': 'Academia de Pago', 'teamType': 'Company/Organization'}
cuentas = {'DVTDeveloperAccountManagerAppleIDLists': {'IDE.Prod': ['usuaria@example.com']}}
if cual == 'dato':
    # el equipo, dentro de un dato: un archivo de NSKeyedArchiver en un plist binario (como podría guardarlo Xcode 27)
    U = plistlib.UID
    objetos = ['$null',
               {'NS.keys': [U(2)], 'NS.objects': [U(3)], '$class': U(11)},
               '6F1C0C4E-1111-2222-3333-444455556666',
               {'NS.objects': [U(4)], '$class': U(12)},
               {'NS.keys': [U(5), U(6), U(7), U(8)], 'NS.objects': [U(9), U(10), U(13), True], '$class': U(11)},
               'teamID', 'teamName', 'teamType', 'isFreeProvisioningTeam', personal, 'Usuaria Ejemplo (Personal Team)',
               {'$classname': 'NSDictionary', '$classes': ['NSDictionary', 'NSObject']},
               {'$classname': 'NSArray', '$classes': ['NSArray', 'NSObject']},
               'Personal Team']
    archivo = {'$archiver': 'NSKeyedArchiver', '$version': 100000, '$top': {'root': U(1)}, '$objects': objetos}
    datos = dict(cuentas, IDEProvisioningTeamByIdentifier=plistlib.dumps(archivo, fmt=plistlib.FMT_BINARY))
elif cual == 'sin-equipo':
    # la cuenta, sin equipos aún, y un equipo suelto que no se usa (solo se dice qué hay)
    datos = dict(cuentas, IDEProvisioningTeams={'usuaria@example.com': []},
                 IDEProvisioningTeamManagerLastSelectedTeamID=pago, IDELastDeviceSelected='x')
else:
    equipos = {'dos': [q, p], 'personal': [p], 'pago': [q]}[cual]
    datos = {'IDEProvisioningTeams': {'usuaria@example.com': equipos}, 'IDELastDeviceSelected': 'x'}
plistlib.dump(datos, open(ruta, 'wb'))
PYXCODE
}
identidad_en_llavero() {   # identidad_en_llavero EQUIPO: su «Apple Development», como la deja Xcode
  local n="Apple Development: usuaria@example.com (PERSONA123)"
  printf '  1) %s "%s"\n' "$(python3 "$SIM/perfil_falso.py" huella "$1")" "$n" >> "$E/identidades.txt"
  printf '%s\t/UID=PERSONA123/CN=%s/OU=%s/O=Usuaria Ejemplo/C=ES\n' "$n" "$n" "$1" >> "$E/sujetos.txt"
}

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

esperar_salida() {   # lo que escribe tee puede llegar un poco después de que acabe bash
  local a b n=0
  while [ $n -lt 30 ]; do
    a="$(wc -c < "$SIM/salida.txt" 2>/dev/null)"; sleep 0.1; b="$(wc -c < "$SIM/salida.txt" 2>/dev/null)"
    [ "$a" = "$b" ] && return
    n=$((n + 1))
  done
}
correr() {   # correr RESPUESTA [VAR=valor…]: el guion en el Mac simulado; con RESPUESTA, en una terminal que la escribe
  local respuesta="$1" r
  shift
  local entorno=(PATH="$SIM/bin:/usr/bin:/bin" HOME="$SIM/home" TMPDIR="$SIM" TCEE_IPAD_ESPERA=0 "$@")
  if [ -n "$respuesta" ]; then
    python3 "$SIM/terminal.py" "$respuesta" "$SIM/salida.txt" env -i "${entorno[@]}" bash "$GUION"
    r=$?
  else
    env -i "${entorno[@]}" bash "$GUION" < /dev/null > "$SIM/salida.txt" 2>&1
    r=$?
    esperar_salida
  fi
  return $r
}

MALOS=0
TOTAL=0
# caso NOMBRE SALIDA [OPCIÓN…]
#   APARATOS=normal|wifi|sin-ipad|vacio|no-emparejado|modo-apagado|inalcanzable|dos   PREVIO=B (el iPad B, la otra vez)
#   PDFIUM=sacado|paquete|nada|malo   PAQUETE=marco|dylib   SUMA_FIJADA=buena|mala
#   EQUIPOS=dos|personal|pago|certificado|ninguno   EQUIPO_FICHERO=X (en ~/.tcee/ipad/equipo)   PERFIL_GUARDADO=vale|caducado
#   RESPUESTA=s|n (en una terminal; si no, sin terminal)   DOS_VECES=1   MARCAS=1   AJENO=1   SIN_TEMAS=1
#   INSTALADA=1|0|intentada (por defecto, 1 si sale con 0; con 0, ni lo intenta)   MUPDF=con|sin (con: la primera vez que
#   compila, con MuPDF; sin: la app, sin él)   DOCS=ninguno (ningún PDF en el iPad)   REGISTRO=no (no puede traerlo)
#   SIM_…=… (a las órdenes de mentira; SIM_XCODE_EN_APLICACIONES=1 pone además un Xcode en ~/Applications)
#   TEXTO= SIN_TEXTO= LLAMADA= SIN_LLAMADA=
caso() {
  local nombre="$1" esperada="$2"; shift 2
  TOTAL=$((TOTAL + 1))
  local v aparatos="normal" pdfium="sacado" paquete="marco" equipos="dos" respuesta="" dos="" marcas="" ajeno=""
  local sin_temas="" instalada="" mupdf="con" previo="" fijada="" guardado="" fichero_equipo="" docs_esperados="$ESPERADOS"
  local registro=1 xcode_aparte=""
  local sim=()
  for v in "$@"; do
    case "$v" in
      APARATOS=*) aparatos="${v#APARATOS=}" ;;
      PDFIUM=*) pdfium="${v#PDFIUM=}" ;;
      PAQUETE=*) paquete="${v#PAQUETE=}" ;;
      SUMA_FIJADA=*) fijada="${v#SUMA_FIJADA=}" ;;
      EQUIPOS=*) equipos="${v#EQUIPOS=}" ;;
      EQUIPO_FICHERO=*) fichero_equipo="${v#EQUIPO_FICHERO=}" ;;
      PERFIL_GUARDADO=*) guardado="${v#PERFIL_GUARDADO=}" ;;
      RESPUESTA=*) respuesta="${v#RESPUESTA=}" ;;
      DOS_VECES=1) dos=1 ;;
      MARCAS=1) marcas=1; dos=1 ;;
      AJENO=1) ajeno=1; dos=1 ;;
      SIN_TEMAS=1) sin_temas=1; docs_esperados="" ;;
      INSTALADA=*) instalada="${v#INSTALADA=}" ;;
      MUPDF=*) mupdf="${v#MUPDF=}" ;;
      PREVIO=*) previo="${v#PREVIO=}" ;;
      DOCS=ninguno) docs_esperados="" ;;
      REGISTRO=no) registro="" ;;
      SIM_XCODE_EN_APLICACIONES=1) xcode_aparte=1 ;;
      SIM_*) sim+=("$v") ;;
    esac
  done
  if [ -z "$instalada" ]; then if [ "$esperada" = 0 ]; then instalada=1; else instalada=0; fi; fi
  # el Mac y el iPad simulados, de nuevo
  rm -rf "$SIM/home" "$E" "$SIM/llamadas.txt" "$SIM/descargas.txt" "$SIM/mapa.txt" "$SIM/mapa-mupdf.txt" \
    "$SIM/derechos-firmados.plist" "$REG"
  mkdir -p "$SIM/home/Applications/TCEE.app" "$DIRPDF" "$E" "$SIM/home/.tcee/ipad"
  echo anterior > "$SIM/home/Applications/TCEE.app/marca"
  [ -n "$xcode_aparte" ] && mkdir -p "$SIM/home/Applications/Xcode.app/Contents/Developer"
  poner_conf "$paquete" "$fijada"
  python3 "$SIM/aparatos.py" "$aparatos" "$IDENT_A" "$UDID_A" "$IDENT_B" "$UDID_B" > "$E/aparatos.json"
  local udid="$UDID_A" ident="$IDENT_A"
  if [ "$previo" = "B" ]; then udid="$UDID_B"; ident="$IDENT_B"; echo "$UDID_B" > "$SIM/home/.tcee/ipad/dispositivo"; fi
  echo "$udid" > "$E/udid"
  local equipo="$EQUIPO_PERSONAL"
  case "$equipos" in
    dos) xcode_plist dos; identidad_en_llavero "$EQUIPO_PERSONAL" ;;
    personal) xcode_plist personal ;;
    pago) xcode_plist pago; equipo="$EQUIPO_PAGO" ;;
    certificado) identidad_en_llavero "$EQUIPO_PERSONAL" ;;
    dato) xcode_plist dato ;;
    sin-equipo) xcode_plist sin-equipo ;;
    perfil) mkdir -p "$SIM/home/Library/Developer/Xcode/UserData/Provisioning Profiles"
            python3 "$SIM/perfil_falso.py" "$SIM/home/Library/Developer/Xcode/UserData/Provisioning Profiles/viejo.mobileprovision" \
              "$EQUIPO_PERSONAL" "es.oposiciontcee.otra" "$UDID_A" 3 ;;
  esac
  if [ -n "$fichero_equipo" ]; then echo "$fichero_equipo" > "$SIM/home/.tcee/ipad/equipo"; equipo="$fichero_equipo"; fi
  local id_app
  id_app="es.oposiciontcee.ipad.$(printf '%s' "$equipo" | tr '[:upper:]' '[:lower:]')"
  if [ -n "$guardado" ]; then
    mkdir -p "$SIM/home/.tcee/ipad/firma"
    local dias=7; [ "$guardado" = "caducado" ] && dias=-1
    python3 "$SIM/perfil_falso.py" "$SIM/home/.tcee/ipad/firma/$id_app.mobileprovision" "$equipo" "$id_app" "$udid" "$dias"
  fi
  case "$pdfium" in
    sacado) tar -xzf "$SIM/paquete-$paquete.tgz" -C "$DIRPDF"       # como lo deja el guion: con la suma de la biblioteca
            if [ "$paquete" = "marco" ]; then sha256sum "$DIRPDF/lib/pdfium.framework/pdfium" | cut -d' ' -f1 > "$DIRPDF/biblioteca.sha256"
            else sha256sum "$DIRPDF/lib/libpdfium.dylib" | cut -d' ' -f1 > "$DIRPDF/biblioteca.sha256"; fi ;;
    paquete) cp "$SIM/paquete-$paquete.tgz" "$DIRPDF/$PDFIUM_PAQUETE_IPAD" ;;
    malo) cp "$SIM/paquete-malo.tgz" "$DIRPDF/$PDFIUM_PAQUETE_IPAD" ;;
  esac
  local veces=1; [ -n "$dos" ] && veces=2
  local codigo=0 vez docs="$E/contenedor/$id_app/Documents" fuente2="$T/Ejercicio-3/Parte-A/3.A.2/3.A.2.pdf"
  [ -n "$sin_temas" ] && mv "$T" "$T.aparte"
  for vez in $(seq 1 $veces); do
    if [ "$vez" = 2 ]; then
      rm -f "$SIM/llamadas.txt" "$SIM/descargas.txt"
      if [ -n "$marcas" ]; then
        echo " marcas" >> "$docs/3.A.1.pdf"                     # la app guardó marcas en él
        cp "$fuente2" "$SIM/3.A.2.antes"
        echo " compilado otra vez" >> "$fuente2"                 # el tema, compilado otra vez
      fi
      if [ -n "$ajeno" ]; then
        echo " de otro" >> "$docs/3.A.1.pdf"                     # otro, con el mismo nombre, y sin lo apuntado en el Mac
        rm -f "$SIM/home/.tcee/ipad/dispositivo-copias.tsv"
      fi
    fi
    correr "$respuesta" "${sim[@]}"
    codigo=$?
  done
  [ -n "$sin_temas" ] && mv "$T.aparte" "$T"
  local motivo="" A="$E/instalada/TCEE.app" llamada f
  if [ -n "$marcas" ]; then
    grep -q " marcas" "$docs/3.A.1.pdf" 2>/dev/null || motivo="$motivo pisó el PDF con marcas guardadas en la app;"
    cmp -s "$fuente2" "$docs/3.A.2.pdf" || motivo="$motivo no puso al día el PDF del tema compilado otra vez;"
    mv -f "$SIM/3.A.2.antes" "$fuente2"
  fi
  if [ -n "$ajeno" ]; then
    grep -q " de otro" "$docs/3.A.1.pdf" 2>/dev/null || motivo="$motivo pisó un PDF que no había puesto;"
  fi
  [ "$codigo" = "$esperada" ] || motivo="$motivo salida $codigo (esperada $esperada);"
  [ -f "$SIM/home/Applications/TCEE.app/marca" ] || motivo="$motivo tocó la app del Mac;"
  head -1 "$REG" 2>/dev/null | grep -q "^Instalar la app TCEE en el iPad" || motivo="$motivo no dejó el registro en app/.ipad-dispositivo.log;"
  grep -q "simctl" "$SIM/llamadas.txt" 2>/dev/null && motivo="$motivo usó el simulador;"
  grep -qE "^devicectl device (uninstall|erase|delete|remove|reboot)" "$SIM/llamadas.txt" 2>/dev/null && motivo="$motivo borró algo del iPad;"
  if grep "^devicectl device copy to" "$SIM/llamadas.txt" 2>/dev/null | grep -vq -- "--domain-type appDataContainer --domain-identifier $id_app"; then
    motivo="$motivo copió fuera de los datos de la app;"
  fi
  # swiftc: lo mismo que el simulador, para el iPad
  llamada="$(grep "^swiftc " "$SIM/llamadas.txt" 2>/dev/null | tail -1)"
  if [ -n "$llamada" ]; then
    for f in "-O -parse-as-library -swift-version 5 -module-name TCEE -target arm64-apple-ios17.0 -sdk $SIM/sdk/iPhoneOS.sdk"; do
      printf '%s' "$llamada" | grep -qF -- "$f" || motivo="$motivo swiftc sin «${f}»;"
    done
    printf '%s' "$llamada" | grep -q -- "-simulator" && motivo="$motivo swiftc para el simulador;"
    for f in $NUCLEO; do
      printf '%s' "$llamada" | grep -q "app/mac/Visor/$f.swift" || motivo="$motivo swiftc sin Visor/$f.swift;"
    done
    for f in "$SIM"/TCEE/main/app/ipad/*.swift; do
      printf '%s' "$llamada" | grep -q "app/ipad/$(basename "$f")" || motivo="$motivo swiftc sin app/ipad/$(basename "$f");"
    done
    printf '%s' "$llamada" | grep -qE "MesaLectura|LienzoCapas|/Lectura\.swift|/TCEE\.swift|/Pruebas/|/firma/" \
      && motivo="$motivo swiftc con piezas del Mac o de la firma;"
    local marco_o_dylib="Frameworks/pdfium.framework/pdfium"; [ "$paquete" = "dylib" ] && marco_o_dylib="Frameworks/libpdfium.dylib"
    printf '%s' "$llamada" | grep -q -- "-I .*/CPDFium .*-Xlinker .*/$marco_o_dylib -Xlinker -rpath -Xlinker @executable_path/Frameworks" \
      || motivo="$motivo no enlazó PDFium del iPad con su rpath;"
    for h in fpdfview.h fpdf_edit.h fpdf_text.h fpdf_doc.h fpdf_annot.h; do
      grep -q "header \"$h\"" "$SIM/mapa.txt" 2>/dev/null || motivo="$motivo el mapa de módulo no lleva $h;"
    done
    if [ "$mupdf" = "con" ]; then      # la primera vez que compila, con MuPDF (si no compila, la segunda es sin él)
      local dm="$SIM/home/.tcee/mupdf-ios/$MUPDF_VERSION_IPAD/dispositivo" primera
      primera="$(grep "^swiftc " "$SIM/llamadas.txt" | head -1)"
      for f in "-I $SIM/TCEE/main/app/mac/MuPDF" "-Xlinker $dm/guardar.o" "-Xlinker $dm/libmupdf.a" "-Xlinker $dm/libmupdf-third.a" "-lc++"; do
        printf '%s' "$primera" | grep -qF -- "$f" || motivo="$motivo swiftc sin «${f}»;"
      done
      grep -q "module CMuPDFGuardar" "$SIM/mapa-mupdf.txt" 2>/dev/null || motivo="$motivo sin el módulo CMuPDFGuardar;"
      grep -q "^instalar_mupdf_ios 17.0 dispositivo$" "$SIM/llamadas.txt" || motivo="$motivo no preparó MuPDF para el iPad;"
    else
      printf '%s' "$llamada" | grep -q "guardar.o" && motivo="$motivo se enlazó con MuPDF;"
    fi
  fi
  if [ "$instalada" = 1 ]; then
    [ -f "$A/TCEE" ] || motivo="$motivo no instaló la app en el iPad;"
    grep -q "^devicectl device install app --device $ident .*/TCEE.app$" "$SIM/llamadas.txt" 2>/dev/null \
      || motivo="$motivo no la instaló en el iPad que tocaba ($ident);"
    [ -f "$A/PkgInfo" ] || motivo="$motivo sin PkgInfo;"
    local plist
    plist="$(python3 - "$A/Info.plist" "$VERSION" "$id_app" <<'PY' 2>&1
import plistlib, sys
ruta, version, ident = sys.argv[1:4]
assert open(ruta, 'rb').read(6) == b'bplist', 'no está en binario'
d = plistlib.load(open(ruta, 'rb'))
esperado = {'CFBundleIdentifier': ident, 'CFBundleExecutable': 'TCEE', 'CFBundleShortVersionString': version,
            'MinimumOSVersion': '17.0', 'CFBundleSupportedPlatforms': ['iPhoneOS'], 'DTSDKName': 'iphoneos27.3',
            'DTPlatformName': 'iphoneos', 'DTPlatformVersion': '27.3', 'UIDeviceFamily': [2],
            'UIRequiredDeviceCapabilities': ['arm64'], 'UIFileSharingEnabled': True,
            'LSSupportsOpeningDocumentsInPlace': True}
for k, v in esperado.items():
    assert d.get(k) == v, f'{k} = {d.get(k)!r}'
e = d['UIApplicationSceneManifest']['UISceneConfigurations']['UIWindowSceneSessionRoleApplication'][0]
assert e['UISceneDelegateClassName'] == 'EscenaTCEE', 'escena'
print(d['TCEEPDFium'])
PY
)"
    case "$plist" in
      *Error*|*assert*|*Traceback*) motivo="$motivo Info.plist: $(printf '%s' "$plist" | tail -1);" ;;
      *) [ "$plist" = "$PDFIUM_VERSION_LARGA ($PDFIUM_VERSION)" ] || motivo="$motivo Info.plist no dice la versión de PDFium ($plist);" ;;
    esac
    local comprobado
    comprobado="$(python3 - "$A/embedded.mobileprovision" "$SIM/derechos-firmados.plist" "$equipo" "$id_app" <<'PY' 2>&1
import plistlib, sys
perfil, derechos, equipo, ident = sys.argv[1:5]
p = plistlib.load(open(perfil, 'rb'))
assert p['TeamIdentifier'] == [equipo], 'el perfil no es del equipo'
assert p['Entitlements']['application-identifier'] == equipo + '.' + ident, 'el perfil no es de la app'
d = plistlib.load(open(derechos, 'rb'))
assert d == p['Entitlements'], 'la app no se firmó con los derechos del perfil'
print('bien')
PY
)"
    [ "$comprobado" = "bien" ] || motivo="$motivo perfil o derechos: $(printf '%s' "$comprobado" | tail -1);"
    local huella n_pdfium n_app objeto_pdfium="Frameworks/pdfium.framework"
    [ "$paquete" = "dylib" ] && objeto_pdfium="Frameworks/libpdfium.dylib"
    huella="$(python3 "$SIM/perfil_falso.py" huella "$equipo")"
    n_pdfium="$(grep -n "^codesign --force --sign $huella --timestamp=none .*/$objeto_pdfium$" "$SIM/llamadas.txt" | tail -1 | cut -d: -f1)"
    n_app="$(grep -n "^codesign --force --sign $huella --timestamp=none .*--entitlements .*/TCEE.app$" "$SIM/llamadas.txt" | tail -1 | cut -d: -f1)"
    if [ -z "$n_pdfium" ] || [ -z "$n_app" ] || [ "$n_pdfium" -gt "$n_app" ]; then
      motivo="$motivo no firmó PDFium y después la app, con la identidad del perfil y sus derechos;"
    fi
    grep -q "^codesign .* --sign - " "$SIM/llamadas.txt" && motivo="$motivo firmó algo ad hoc (en el iPad no vale);"
    if [ "$paquete" = "marco" ]; then
      local marco
      marco="$(python3 - "$A/Frameworks/pdfium.framework/Info.plist" "$DIRPDF/lib/pdfium.framework/Info.plist" <<'PY' 2>&1
import plistlib, sys
d = plistlib.load(open(sys.argv[1], 'rb'))
for k, v in {'CFBundleExecutable': 'pdfium', 'CFBundlePackageType': 'FMWK', 'CFBundleSupportedPlatforms': ['iPhoneOS'],
             'MinimumOSVersion': '16.0', 'CFBundleShortVersionString': '160.0.8193'}.items():
    assert d.get(k) == v, f'{k} = {d.get(k)!r}'
assert d.get('CFBundleIdentifier'), 'sin CFBundleIdentifier'
assert list(plistlib.load(open(sys.argv[2], 'rb'))) == ['CFBundleExecutable'], 'cambió el de ~/.tcee/pdfium'
print('bien')
PY
)"
      [ "$marco" = "bien" ] || motivo="$motivo Info.plist de PDFium: $(printf '%s' "$marco" | tail -1);"
    else
      [ -f "$A/Frameworks/libpdfium.dylib" ] || motivo="$motivo la app no lleva libpdfium.dylib;"
    fi
    [ -f "$A/PDFium/LICENSE" ] && [ -f "$A/PDFium/licenses/pdfium.txt" ] || motivo="$motivo la app no lleva las licencias de PDFium;"
    if [ "$mupdf" = "con" ]; then
      [ -f "$A/MuPDF/COPYING" ] || motivo="$motivo la app no lleva la licencia de MuPDF;"
      grep -qF "MuPDF $MUPDF_VERSION_IPAD, dentro de la app" "$SIM/salida.txt" || motivo="$motivo no dice que lleva MuPDF;"
    else
      [ -e "$A/MuPDF" ] && motivo="$motivo la app lleva MuPDF;"
      grep -q "Aviso: la app se fabrica sin MuPDF" "$SIM/salida.txt" || motivo="$motivo no avisa de que va sin MuPDF;"
    fi
    llamada="$(grep "^xcodebuild -project" "$SIM/llamadas.txt" | head -1)"
    for f in "-scheme TCEEFirma" "-configuration Debug" "-destination id=$udid" "-allowProvisioningUpdates" \
             "-allowProvisioningDeviceRegistration" "DEVELOPMENT_TEAM=$equipo" "CODE_SIGN_STYLE=Automatic" \
             "PRODUCT_BUNDLE_IDENTIFIER=$id_app" "IPHONEOS_DEPLOYMENT_TARGET=17.0" " build"; do
      printf '%s' "$llamada" | grep -qF -- "$f" || motivo="$motivo xcodebuild sin «${f}»;"
    done
  elif [ "$instalada" = "intentada" ]; then
    grep -q "^devicectl device install app --device $ident " "$SIM/llamadas.txt" 2>/dev/null || motivo="$motivo no intentó instalarla;"
    [ -e "$E/instalada" ] && motivo="$motivo quedó instalada;"
  else
    grep -q "^devicectl device install" "$SIM/llamadas.txt" 2>/dev/null && motivo="$motivo tocó el iPad (intentó instalar);"
  fi
  if [ "$esperada" = 0 ]; then
    grep -q "^devicectl device process launch --terminate-existing --device $ident .*$id_app$" "$SIM/llamadas.txt" \
      || motivo="$motivo no abrió la app (con --terminate-existing, en el iPad que tocaba);"
    [ "$(cat "$SIM/home/.tcee/ipad/dispositivo" 2>/dev/null)" = "$udid" ] || motivo="$motivo no apuntó el iPad elegido;"
    if [ -n "$registro" ]; then
      grep -q "app abre: TCEE $VERSION para iPad" "$SIM/home/.tcee/ipad-dispositivo.log" 2>/dev/null \
        || motivo="$motivo no trajo el registro de la app;"
      grep -qF "La app dice: TCEE $VERSION para iPad" "$SIM/salida.txt" || motivo="$motivo no dice lo que dijo la app;"
    fi
    for f in "✅ La app TCEE $VERSION está instalada y abierta en el iPad" "Qué probar (main/APP.md §21, «0.61»)" \
             "1. Abre un PDF de la lista: se lee y se desplaza con el dedo." \
             "2. Elige el Lápiz en la paleta (el botón de debajo de la T) y escribe con el Apple Pencil sobre la página" \
             "3. En el menú del Lápiz, cambia el color y el grosor, y escribe otra vez." \
             "4. Deshaz lo último que has escrito: se va." \
             "5. Vuelve a la lista y abre otra vez el PDF: lo escrito sigue ahí (se ha guardado)." \
             "6. Con el Pencil Pro, apriétalo: la paleta sale junto a la punta (si en Ajustes › Apple Pencil está «Mostrar la" \
             "7. Acerca la punta a la pantalla sin tocarla: se ve su sombra." "vuelve a lanzar esta tarea"; do
      grep -qF "$f" "$SIM/salida.txt" || motivo="$motivo no dice «${f}»;"
    done
    local hay
    hay="$(ls "$docs" 2>/dev/null | sort | tr '\n' ' ' | sed 's/ $//')"
    [ "$hay" = "$docs_esperados" ] || motivo="$motivo PDF en el iPad: «${hay}» (esperados «${docs_esperados}»);"
    if [ -n "$docs_esperados" ] && [ -z "$ajeno" ]; then
      [ "$(grep -c . "$SIM/home/.tcee/ipad/dispositivo-copias.tsv" 2>/dev/null)" = 4 ] || motivo="$motivo no apuntó las cuatro sumas;"
    fi
  fi
  case "$pdfium" in
    nada) if [ "$respuesta" = "s" ] && [ -z "$dos" ]; then
            grep -q "$PDFIUM_URL_BASE/$PDFIUM_PAQUETE_IPAD" "$SIM/descargas.txt" 2>/dev/null || motivo="$motivo no descargó el paquete del iPad;"
          else
            [ -f "$SIM/descargas.txt" ] && motivo="$motivo descargó sin el visto bueno (o la segunda vez);"
          fi ;;
    sacado) [ -f "$SIM/descargas.txt" ] && motivo="$motivo descargó sin hacer falta;" ;;
  esac
  for v in "$@"; do
    case "$v" in
      TEXTO=*) grep -qF -- "${v#TEXTO=}" "$SIM/salida.txt" || motivo="$motivo no dice «${v#TEXTO=}»;" ;;
      SIN_TEXTO=*) grep -qF -- "${v#SIN_TEXTO=}" "$SIM/salida.txt" && motivo="$motivo dice «${v#SIN_TEXTO=}»;" ;;
      LLAMADA=*) grep -qF -- "${v#LLAMADA=}" "$SIM/llamadas.txt" 2>/dev/null || motivo="$motivo sin la llamada «${v#LLAMADA=}»;" ;;
      SIN_LLAMADA=*) grep -qF -- "${v#SIN_LLAMADA=}" "$SIM/llamadas.txt" 2>/dev/null && motivo="$motivo con la llamada «${v#SIN_LLAMADA=}»;" ;;
    esac
  done
  if [ -z "$motivo" ]; then echo "✔ $nombre"; else echo "✘ $nombre:$motivo"; sed 's/^/    /' "$SIM/salida.txt" | tail -16; MALOS=$((MALOS + 1)); fi
}

# La primera vez, y la segunda
caso "todo bien la primera vez: pregunta y, con «s», descarga PDFium; firma, instala, copia los PDF y la abre" 0 PDFIUM=nada \
  RESPUESTA=s "TEXTO=Hace falta PDFium para el iPad" "TEXTO=De dónde: github.com/bblanchon/pdfium-binaries, versión chromium/8193" \
  "TEXTO=Cuánto ocupa:" "TEXTO=¿Lo descargo? Escribe s y pulsa Intro:" "TEXTO=Queda apuntada en" \
  "TEXTO=En Xcode hay 2 equipos: uso el personal (gratuito), «Usuaria Ejemplo (Personal Team)» (ABCDE12345)." \
  "TEXTO=es.oposiciontcee.ipad.abcde12345" "TEXTO=4 copiados ahora" "TEXTO=Para instalar sin cable la próxima vez: no hace falta nada más" \
  "TEXTO=a su Info.plist le faltaba" "TEXTO=vuelve ahora a su lista de PDF" "LLAMADA=--user mobile" "LLAMADA=--environment-variables {\"MallocSpaceEfficient\": \"1\"}" \
  "LLAMADA=PlistBuddy Set :CFBundleIdentifier es.oposiciontcee.ipad.abcde12345"
caso "segunda vez: sin preguntar ni descargar, sin pisar el PDF con marcas y poniendo al día el tema compilado otra vez" 0 \
  PDFIUM=nada RESPUESTA=s MARCAS=1 "SIN_TEXTO=¿Lo descargo?" "TEXTO=1 copiados ahora, 2 que ya" \
  "TEXTO=y 1 con marcas guardadas en la app" "TEXTO=El registro de la app de la otra vez, traído del iPad"
caso "un PDF con el mismo nombre que no puso la tarea: no lo toca" 0 AJENO=1 "TEXTO=hay uno con ese nombre que no puse yo"
# PDFium: la descarga solo con «s»
caso "descarga rechazada (n): no descarga, no fabrica y no toca el iPad" 1 PDFIUM=nada RESPUESTA=n \
  "TEXTO=No he descargado PDFium (no has escrito «s»)" "TEXTO=escribe s y pulsa Intro." "SIN_LLAMADA=swiftc -O" \
  "SIN_LLAMADA=xcodebuild -project"
caso "sin terminal: dice qué es, de dónde y cuánto ocupa, no descarga y dice cómo seguir" 1 PDFIUM=nada \
  "TEXTO=De dónde: github.com/bblanchon/pdfium-binaries" "TEXTO=no se está viendo en una terminal" \
  "TEXTO=Terminal › Ejecutar tarea… › «Instalar la app en el iPad»" "SIN_LLAMADA=swiftc -O"
caso "un paquete guardado que no es el bueno: pregunta, descarga el bueno y sigue" 0 PDFIUM=malo RESPUESTA=s "TEXTO=¿Lo descargo?"
caso "lo descargado no es el paquete de pdfium.conf: no lo usa" 1 PDFIUM=nada RESPUESTA=s SIM_PAQUETE_MALO=1 \
  "TEXTO=Lo descargado no es el paquete que dice app/ipad/pdfium.conf" "SIN_LLAMADA=swiftc -O"
caso "sin red al descargar PDFium: lo dice" 1 PDFIUM=nada RESPUESTA=s SIM_SIN_RED=1 "TEXTO=No se pudo descargar PDFium"
caso "solo el paquete: lo saca sin preguntar y apunta la suma de la biblioteca" 0 PDFIUM=paquete "SIN_TEXTO=¿Lo descargo?" \
  "TEXTO=Queda apuntada en"
caso "la suma de la biblioteca, fijada en pdfium.conf: manda y no apunta otra" 0 PDFIUM=paquete SUMA_FIJADA=buena \
  "SIN_TEXTO=Queda apuntada"
caso "la biblioteca no cumple la suma fijada: no la usa" 1 PDFIUM=paquete SUMA_FIJADA=mala "TEXTO=no cumple su suma" \
  "SIN_LLAMADA=swiftc -O"
caso "PDFium con libpdfium.dylib en vez del marco" 0 PAQUETE=dylib
# El iPad
caso "sin iPad (solo un iPhone): conectarlo, desbloquearlo y «Confiar»" 1 APARATOS=sin-ipad \
  "TEXTO=No veo ningún iPad conectado a este Mac (veo: iPhone de prueba (iPhone 17 Pro))" "TEXTO=pulsa «Confiar»" \
  "SIN_LLAMADA=swiftc -O" "SIN_LLAMADA=xcodebuild -project"
caso "ningún aparato: lo mismo" 1 APARATOS=vacio "TEXTO=No veo ningún iPad conectado a este Mac. Conéctalo con el cable"
caso "devicectl contesta algo que no se entiende: lo enseña" 1 APARATOS=basura "TEXTO=No entiendo lo que contesta devicectl" \
  "TEXTO={esto no es JSON" "SIN_LLAMADA=swiftc -O"
caso "el iPad sin emparejar (solo «Confiar»): lo empareja con devicectl manage pair y sigue" 0 APARATOS=no-emparejado \
  "TEXTO=Según devicectl: emparejado «unpaired»" "TEXTO=y lo doy yo ahora" "TEXTO=Emparejado con este Mac." \
  "TEXTO=Según devicectl: emparejado «paired»" "LLAMADA=devicectl manage pair --device $IDENT_A"
caso "el iPad no se deja emparejar: Device Hub y «Pair», sin fabricar nada" 1 APARATOS=no-emparejado SIM_EMPAREJAR=roto \
  "TEXTO=no está emparejado con este Mac para instalar apps tuyas («Confiar» no basta)" \
  "TEXTO=ve a Xcode › Open Developer Tool › Device Hub. Elige el iPad" "TEXTO=si sale el botón «Pair», púlsalo" \
  "TEXTO=Pairing with the device failed" "SIN_LLAMADA=swiftc -O" "SIN_LLAMADA=devicectl device install"
caso "con un Xcode anterior al 27: Window › Devices and Simulators" 1 APARATOS=no-emparejado SIM_EMPAREJAR=roto SIM_XCODE_26=1 \
  "TEXTO=ve a Window › Devices and Simulators. Elige el iPad" "SIN_TEXTO=Device Hub"
caso "devicectl no entiende --device al emparejar: lo prueba sin él" 0 APARATOS=no-emparejado SIM_EMPAREJAR=sin-device \
  "TEXTO=lo pruebo sin él" "TEXTO=Emparejado con este Mac."
caso "emparejado ahora, con el Modo de desarrollador apagado: dónde está, sin fabricar nada" 1 APARATOS=no-emparejado \
  SIM_MODO_TRAS_EMPAREJAR=disabled "TEXTO=Emparejado con este Mac." \
  "TEXTO=entra en Privacidad y seguridad y baja hasta el final: Modo de desarrollador" "TEXTO=pulsa «Reiniciar»" \
  "SIN_LLAMADA=swiftc -O"
caso "el iPad, emparejado pero fuera de alcance: conectarlo" 1 APARATOS=inalcanzable "TEXTO=no está al alcance ahora"
caso "modo de desarrollador apagado: dónde encenderlo" 1 APARATOS=modo-apagado \
  "TEXTO=cierra Ajustes del todo y vuelve a abrirlo" "TEXTO=baja hasta el final: Modo de desarrollador" \
  "TEXTO=pulsa «Reiniciar»" "TEXTO=si sale el botón «Pair», púlsalo" "SIN_LLAMADA=swiftc -O" "SIN_LLAMADA=devicectl manage pair"
caso "por wifi: lo dice y no explica lo del cable" 0 APARATOS=wifi "TEXTO=por wifi" "SIN_TEXTO=Para instalar sin cable" \
  "SIN_TEXTO=Connect via network"
caso "dos iPad: el de la otra vez" 0 APARATOS=dos PREVIO=B "TEXTO=«iPad de casa»" "TEXTO=hay 2 iPad: uso este"
# La cuenta y la firma
caso "sin cuenta en Xcode ni certificado: dónde añadirla y cómo hacer el certificado" 1 EQUIPOS=ninguno \
  "TEXTO=Xcode › Settings › Apple Accounts" "TEXTO=Manage Certificates… › el «+» de abajo › Apple Development › Done" \
  "TEXTO=esta tarea nunca la pide" "TEXTO=Las preferencias de Xcode (defaults export com.apple.dt.Xcode): no se pueden leer." \
  "SIN_LLAMADA=xcodebuild -project" "SIN_LLAMADA=swiftc -O"
caso "la cuenta en Xcode, aún sin equipo: qué ha mirado, sin valores ni correos, y cómo hacer el certificado" 1 EQUIPOS=sin-equipo \
  "TEXTO=Manage Certificates… › el «+» de abajo › Apple Development" "TEXTO=Identidades de firma en el llavero: 0" \
  "TEXTO=Perfiles de Xcode en el disco: 0." "TEXTO=IDEProvisioningTeams.<correo>: lista de 0" \
  "TEXTO=DVTDeveloperAccountManagerAppleIDLists.IDE.Prod: lista de 1" \
  "TEXTO=IDEProvisioningTeamManagerLastSelectedTeamID: texto de 10, como un equipo" \
  "TEXTO=DVTDeveloperAccountManagerAppleIDLists: diccionario de 1" "SIN_TEXTO=usuaria@example.com" "SIN_TEXTO=PAGO123456" \
  "SIN_LLAMADA=xcodebuild -project"
caso "el equipo, guardado dentro de un dato de las preferencias (un archivo de NSKeyedArchiver)" 0 EQUIPOS=dato \
  "TEXTO=Cuenta de Apple en Xcode: el equipo personal (gratuito) «Usuaria Ejemplo (Personal Team)» (ABCDE12345)."
caso "el equipo, de un perfil de Xcode del disco (sin nada en las preferencias ni en el llavero)" 0 EQUIPOS=perfil \
  "TEXTO=Equipo de desarrollo, de un perfil de Xcode de este Mac: ABCDE12345 («Usuaria Ejemplo»)."
caso "la cuenta de Xcode sin sesión (No Accounts): dónde arreglarlo, sin tocar el iPad" 1 SIM_XCODEBUILD=cuenta \
  "TEXTO=error: No Accounts" "TEXTO=Xcode › Settings › Apple Accounts" "SIN_LLAMADA=swiftc -O"
caso "el llavero no deja a Xcode usar el certificado: lo dice" 1 SIM_XCODEBUILD=llavero \
  "TEXTO=macOS no ha dejado a Xcode usar tu certificado del llavero" "SIN_TEXTO=El iPad está bloqueado" "SIN_LLAMADA=swiftc -O"
caso "xcodebuild del perfil falla: lo que dijo, sin tocar el iPad" 1 SIM_XCODEBUILD=roto "TEXTO=error: simulado" \
  "TEXTO=Xcode no ha podido hacer el perfil de la app" "SIN_LLAMADA=swiftc -O"
caso "sin red para el perfil, con el de la otra vez aún válido: lo usa y avisa" 0 SIM_XCODEBUILD=red PERFIL_GUARDADO=vale \
  "TEXTO=uso el perfil de la otra vez" "TEXTO=sin internet"
caso "sin red para el perfil y el de la otra vez caducado: no sigue" 1 SIM_XCODEBUILD=red PERFIL_GUARDADO=caducado \
  "TEXTO=sin internet" "SIN_LLAMADA=swiftc -O"
caso "Xcode no ve el iPad como destino: el perfil, para iOS en general" 0 SIM_XCODEBUILD=sin-destino \
  "LLAMADA=-destination generic/platform=iOS" "TEXTO=lo intento para iOS en general"
caso "el perfil no lleva el iPad: no lo instala" 1 SIM_XCODEBUILD=sin-perfil-ipad "TEXTO=no incluye este iPad" "SIN_LLAMADA=swiftc -O"
caso "solo el certificado del llavero: el equipo, de su OU" 0 EQUIPOS=certificado \
  "TEXTO=del certificado «Apple Development: usuaria@example.com (PERSONA123)» del llavero: ABCDE12345."
caso "el mismo certificado, con el openssl de OpenSSL 3" 0 EQUIPOS=certificado SIM_OPENSSL3=1 "TEXTO=del llavero: ABCDE12345."
caso "solo un equipo de pago en Xcode: lo usa y lo dice" 0 EQUIPOS=pago \
  "TEXTO=En Xcode no veo ningún equipo personal (gratuito): uso «Academia de Pago» (PAGO123456)" \
  "TEXTO=es.oposiciontcee.ipad.pago123456"
caso "el equipo de ~/.tcee/ipad/equipo manda" 0 EQUIPO_FICHERO=PAGO123456 "TEXTO=el de ~/.tcee/ipad/equipo"
caso "no se puede firmar: lo dice y no toca el iPad" 1 SIM_FALLO_FIRMA=1 "TEXTO=No se pudo firmar PDFium con tu certificado"
caso "un codesign sin --generate-entitlement-der: firma sin él" 0 SIM_SIN_DER=1 \
  "LLAMADA=codesign --force --sign $(python3 "$SIM/perfil_falso.py" huella "$EQUIPO_PERSONAL") --timestamp=none --entitlements"
# Fabricar
caso "con MuPDF no compila: sin MuPDF" 0 SIM_FALLO_CON_MUPDF=1 MUPDF=sin "TEXTO=Pruebo sin MuPDF" \
  "TEXTO=Aviso: la app se fabrica sin MuPDF (con MuPDF no compilaba"
caso "sin MuPDF: la fabrica sin guardar las marcas" 0 SIM_MUPDF=no MUPDF=sin "TEXTO=Aviso: la app se fabrica sin MuPDF (simulado: no se pudo)" \
  "TEXTO=Sin MuPDF: las marcas se hacen y se ven"
caso "no compila: no toca el iPad" 1 SIM_FALLO_SWIFT=1 "TEXTO=No se pudo fabricar la app del iPad" "TEXTO=No he tocado el iPad"
# Xcode
caso "sin Xcode: lo dice" 1 SIM_SIN_SDK=1 "TEXTO=No encuentro Xcode con el SDK del iPad" "SIN_LLAMADA=devicectl"
caso "xcode-select en las herramientas: el Xcode de Aplicaciones" 0 SIM_SIN_SDK=1 SIM_XCODE_EN_APLICACIONES=1 "TEXTO=Uso el Xcode de"
caso "licencia de Xcode sin aceptar: lo dice" 1 SIM_LICENCIA=1 "TEXTO=licencia de Xcode"
caso "un Xcode sin devicectl: Xcode 15 o posterior" 1 SIM_SIN_DEVICECTL=1 "TEXTO=hace falta Xcode 15 o"
caso "devicectl no contesta: lo dice" 1 SIM_DEVICECTL_ROTO=1 "TEXTO=No puedo preguntar a este Mac por el iPad"
# Instalar y abrir
caso "el iPad no deja más apps (cuenta gratuita: 3)" 1 INSTALADA=intentada SIM_INSTALAR=apps "TEXTO=caben como mucho 3 a la vez"
caso "el iPad no acepta la app por otra cosa: lo que dijo" 1 INSTALADA=intentada SIM_INSTALAR=roto \
  "TEXTO=El iPad no ha aceptado la app (lo que dijo, justo encima)" "SIN_LLAMADA=device process launch"
caso "abrir falla porque el iPad no se fía de la cuenta: dónde «Confiar»" 1 INSTALADA=1 SIM_LANZAR=confiar \
  "TEXTO=Ajustes › General › VPN y gestión de dispositivos" \
  "TEXTO=«Apple Development: usuaria@example.com (PERSONA123)» › «Confiar en usuaria@example.com» › Confiar" \
  "TEXTO=vuelve a"
caso "iPad bloqueado al abrir: desbloquearlo" 1 INSTALADA=1 SIM_LANZAR=bloqueado "TEXTO=no se abre con el iPad bloqueado" \
  "TEXTO=Desbloquea el iPad"
caso "la app se cae al abrirse: lo que dijo" 1 INSTALADA=1 SIM_LANZAR=cae "TEXTO=La app se ha cerrado al abrirse" \
  "TEXTO=Fatal error: simulado al abrirse"
caso "devicectl no deja pasar variables: la abre sin ellas" 0 SIM_LANZAR=sin-entorno \
  "TEXTO=la abro sin MallocSpaceEfficient=1" "LLAMADA=lanzar es.oposiciontcee.ipad.abcde12345 entorno=- terminar=True"
caso "sin la lista de procesos: no sabe si sigue abierta, y lo dice" 0 SIM_PROCESOS_ROTO=1 "TEXTO=No he podido comprobar si la app sigue abierta"
# Los PDF de sus Documentos
caso "devicectl no entiende --user: --username" 0 SIM_SOLO_USERNAME=1 "LLAMADA=--username mobile"
caso "listar quiere --username y copiar no lo entiende (Xcode 27.3): la forma, para cada orden" 0 SIM_OPCIONES_MEZCLADAS=1 \
  "TEXTO=4 copiados ahora" "SIN_TEXTO=no se pudieron copiar" "LLAMADA=--username mobile"
caso "devicectl no entiende --subdirectory: la lista entera de los datos de la app" 0 SIM_SIN_SUBDIRECTORIO=1 \
  "TEXTO=4 copiados ahora"
caso "sin la lista de ficheros: copia solo los que no están" 0 SIM_INFO_FILES_ROTO=1 "TEXTO=4 copiados ahora"
caso "sin la lista de ficheros, la segunda vez: tampoco pisa el PDF con marcas" 0 SIM_INFO_FILES_ROTO=1 MARCAS=1 \
  "TEXTO=y 1 con marcas guardadas en la app"
caso "sin lista y sin poder leer el iPad: no copia nada y dice cómo pasarlos" 0 SIM_INFO_FILES_ROTO=1 SIM_LEER_ROTO=1 DOCS=ninguno REGISTRO=no \
  "TEXTO=4 que no he podido leer en el iPad" "TEXTO=pásalos tú con el Finder" "TEXTO=No he podido traer el registro" \
  "SIN_LLAMADA=devicectl device copy to"
caso "no se puede copiar al iPad: lo dice y la abre igual" 0 SIM_COPIAR_ROTO=1 DOCS=ninguno "TEXTO=4 no se pudieron copiar"
caso "sin PDF de temas: avisa y la abre igual" 0 SIN_TEMAS=1 "TEXTO=no he encontrado PDF compilados de temas"

# Lo fijo del repositorio
fijo() {   # fijo NOMBRE (y la comprobación, ya hecha: con $? 0, bien)
  TOTAL=$((TOTAL + 1))
  if [ "$2" = 0 ]; then echo "✔ $1"; else echo "✘ $1"; MALOS=$((MALOS + 1)); fi
}
# El bash del Mac (3.2) toma como parte del nombre de una variable el primer byte de la letra no ASCII que la sigue: «$NOMBRE»»
# salía «�» en la primera prueba en el iPad (24/12/2026). En todos los guiones, «${NOMBRE}» delante de una letra no ASCII.
python3 - "$MAIN" <<'PY'
import os, re, sys
raiz = sys.argv[1]
pegada = re.compile(rb'\$[A-Za-z_][A-Za-z0-9_]*(?=[\x80-\xff])')
malos = []
for carpeta, dirs, ficheros in os.walk(raiz):
    dirs[:] = [d for d in dirs if d not in ('.git', 'node_modules', '.build')]
    for nombre in ficheros:
        if nombre.endswith('.sh'):
            r = os.path.join(carpeta, nombre)
            with open(r, 'rb') as f:
                for n, linea in enumerate(f.read().split(b'\n'), 1):
                    if not linea.lstrip().startswith(b'#') and pegada.search(linea):
                        malos.append('%s:%d' % (os.path.relpath(r, raiz), n))
if malos:
    print('   pegadas: ' + ', '.join(malos[:20]))
    sys.exit(1)
PY
fijo "ninguna variable pegada a una letra no ASCII en los guiones (el bash 3.2 del Mac se come la letra: \${NOMBRE})" $?
# compilar() y la lista de fuentes, iguales que los del simulador (lo único distinto: «< /dev/null»)
extraer() { awk '/^compilar\(\) \{/,/^\}/' "$1" | sed 's| < /dev/null||'; }
fuentes() { awk '/^FUENTES=\(\)$/,/FUENTES\+=\("\$f"\); done$/' "$1"; }
[ -n "$(extraer "$MAIN/scripts/instalar_ipad.sh")" ] && [ "$(extraer "$MAIN/scripts/instalar_ipad.sh")" = "$(extraer "$MAIN/scripts/instalar_ipad_dispositivo.sh")" ] \
  && [ -n "$(fuentes "$MAIN/scripts/instalar_ipad.sh")" ] && [ "$(fuentes "$MAIN/scripts/instalar_ipad.sh")" = "$(fuentes "$MAIN/scripts/instalar_ipad_dispositivo.sh")" ]
fijo "compilar() y la lista de fuentes, como en scripts/instalar_ipad.sh" $?
VERSION_MAC="$(. "$MAIN/app/mac/pdfium.conf"; echo "$PDFIUM_VERSION $PDFIUM_URL_BASE")"
VERSION_IPAD="$(. "$MAIN/app/ipad/pdfium.conf"; echo "$PDFIUM_VERSION $PDFIUM_URL_BASE")"
[ "$VERSION_MAC" = "$VERSION_IPAD" ] && grep -q '^PDFIUM_PAQUETE_IPAD="pdfium-ios-device-arm64.tgz"$' "$MAIN/app/ipad/pdfium.conf" \
  && grep -qE '^PDFIUM_BYTES_IPAD=[0-9]+$' "$MAIN/app/ipad/pdfium.conf" \
  && grep -qE '^PDFIUM_SHA256_IPAD="[0-9a-f]{64}"$' "$MAIN/app/ipad/pdfium.conf" \
  && grep -qE '^PDFIUM_SHA256_BIBLIOTECA_IPAD="([0-9a-f]{64})?"$' "$MAIN/app/ipad/pdfium.conf"
fijo "app/ipad/pdfium.conf: la versión del Mac y el paquete del iPad, con su tamaño, su suma y la de su biblioteca (o vacía)" $?
python3 - "$MAIN/app/ipad/Info.plist" <<'PY'
import plistlib, re, sys
d = plistlib.loads(re.sub(r'__[A-Z_]+__', 'x', open(sys.argv[1], encoding='utf-8').read()).encode('utf-8'))
assert d.get('UIFileSharingEnabled') is True and d.get('LSSupportsOpeningDocumentsInPlace') is True
assert d.get('CFBundleIdentifier') == 'es.oposiciontcee.ipad'
PY
fijo "app/ipad/Info.plist: los Documentos de la app, en Archivos y en el Finder (UIFileSharingEnabled, LSSupportsOpeningDocumentsInPlace)" $?
# las plantillas de la firma: el proyecto se lee con un lector del formato de Xcode (el de los plist antiguos, con comentarios)
python3 - "$MAIN/app/ipad/firma" <<'PY'
import os, re, sys
import xml.etree.ElementTree as ET
carpeta = sys.argv[1]
texto = open(os.path.join(carpeta, 'project.pbxproj'), encoding='utf-8').read()
assert texto.startswith('// !$*UTF8*$!\n'), 'la primera línea tiene que ser la de Xcode'
fichas, i, n = [], 0, len(texto)
while i < n:
    if texto.startswith('/*', i):
        j = texto.find('*/', i + 2)
        assert j >= 0, 'comentario sin cerrar'
        i = j + 2
    elif texto.startswith('//', i):
        j = texto.find('\n', i)
        i = n if j < 0 else j + 1
    elif texto[i].isspace():
        i += 1
    elif texto[i] in '{}()=;,':
        fichas.append(texto[i])
        i += 1
    elif texto[i] == '"':
        j, s = i + 1, []
        while texto[j] != '"':
            if texto[j] == '\\':
                s.append(texto[j + 1])
                j += 2
            else:
                s.append(texto[j])
                j += 1
        fichas.append(('t', ''.join(s)))
        i = j + 1
    else:
        m = re.match(r'[A-Za-z0-9_$+/:.\-]+', texto[i:])
        assert m, 'algo raro: %r' % texto[i:i + 30]
        fichas.append(('t', m.group(0)))
        i += len(m.group(0))
pos = 0
def valor():
    global pos
    f = fichas[pos]
    if f == '{':
        pos += 1
        d = {}
        while fichas[pos] != '}':
            k = fichas[pos]
            assert isinstance(k, tuple), 'clave rara: %r' % (k,)
            assert fichas[pos + 1] == '=', 'falta «=» tras %s' % k[1]
            pos += 2
            d[k[1]] = valor()
            assert fichas[pos] == ';', 'falta «;» tras %s' % k[1]
            pos += 1
        pos += 1
        return d
    if f == '(':
        pos += 1
        l = []
        while fichas[pos] != ')':
            l.append(valor())
            if fichas[pos] == ',':
                pos += 1
            else:
                assert fichas[pos] == ')', 'falta «,» o «)»'
        pos += 1
        return l
    assert isinstance(f, tuple), 'valor raro: %r' % (f,)
    pos += 1
    return f[1]
p = valor()
assert pos == len(fichas), 'sobra algo al final'
o = p['objects']
for x in re.findall(r'\b[0-9A-F]{24}\b', re.sub(r'/\*.*?\*/', '', texto, flags=re.S)):
    assert x in o, 'el objeto %s no está' % x
raiz = o[p['rootObject']]
assert raiz['isa'] == 'PBXProject'
[t] = raiz['targets']
objetivo = o[t]
assert objetivo['isa'] == 'PBXNativeTarget' and objetivo['name'] == 'TCEEFirma'
assert objetivo['productType'] == 'com.apple.product-type.application'
assert o[objetivo['productReference']]['path'] == 'TCEEFirma.app'
ajustes = o[o[objetivo['buildConfigurationList']]['buildConfigurations'][0]]['buildSettings']
for k, v in {'CODE_SIGN_STYLE': 'Automatic', 'GENERATE_INFOPLIST_FILE': 'YES', 'TARGETED_DEVICE_FAMILY': '2',
             'PRODUCT_NAME': '$(TARGET_NAME)', 'SWIFT_VERSION': '5.0'}.items():
    assert ajustes.get(k) == v, '%s = %r' % (k, ajustes.get(k))
proyecto = o[o[raiz['buildConfigurationList']]['buildConfigurations'][0]]['buildSettings']
assert proyecto.get('SDKROOT') == 'iphoneos' and proyecto.get('IPHONEOS_DEPLOYMENT_TARGET') == '17.0'
[fuentes] = [o[f] for f in objetivo['buildPhases'] if o[f]['isa'] == 'PBXSourcesBuildPhase']
[bf] = fuentes['files']
assert o[o[bf]['fileRef']]['path'] == 'Firma.swift'
assert o[raiz['mainGroup']]['isa'] == 'PBXGroup' and o[raiz['productRefGroup']]['isa'] == 'PBXGroup'
esquema = ET.parse(os.path.join(carpeta, 'TCEEFirma.xcscheme')).getroot()
refs = esquema.findall('.//BuildableReference')
assert refs, 'el esquema no fabrica nada'
for r in refs:
    assert r.get('BlueprintIdentifier') == t and r.get('BuildableName') == 'TCEEFirma.app'
    assert r.get('BlueprintName') == 'TCEEFirma' and r.get('ReferencedContainer') == 'container:TCEEFirma.xcodeproj'
swift = open(os.path.join(carpeta, 'Firma.swift'), encoding='utf-8').read()
assert '@main' in swift and 'UIApplicationDelegate' in swift and 'import UIKit' in swift
PY
fijo "app/ipad/firma: el proyecto (se lee entero; la app TCEEFirma, firma automática, iphoneos), su esquema y Firma.swift" $?
python3 - "$MAIN/TCEE.code-workspace" <<'PY'
import json, re, sys
texto = re.sub(r'(?m)^\s*//.*$', '', open(sys.argv[1], encoding='utf-8').read())
tareas = {t['label']: t for t in json.loads(texto)['tasks']['tasks']}
t, s = tareas['Instalar la app en el iPad'], tareas['Probar la app en el simulador de iPad']
assert t['command'] == 'bash main/scripts/instalar_ipad_dispositivo.sh'
for k in ('type', 'options', 'presentation', 'problemMatcher'):
    assert t[k] == s[k], k
PY
fijo "TCEE.code-workspace: la tarea «Instalar la app en el iPad», como la del simulador" $?
[ $MALOS = 0 ] && echo "El iPad de verdad: $TOTAL de $TOTAL" || echo "El iPad de verdad: $MALOS de $TOTAL casos fallan"
exit $MALOS
