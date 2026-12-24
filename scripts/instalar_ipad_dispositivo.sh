#!/bin/bash
# Instala la app TCEE en el iPad de verdad del usuario (desde la 0.61, F6; main/VISOR.md §13). Tarea de VS Code «Instalar la
# app en el iPad». La del simulador es scripts/instalar_ipad.sh: esta fabrica la misma app, con las mismas fuentes y opciones,
# para el iPad (arm64-apple-ios17.0, con el SDK iphoneos), la firma con la cuenta del usuario, la instala, le copia unos PDF de
# temas y la abre.
# - PDFium del iPad (app/ipad/pdfium.conf, la versión del Mac y del simulador): se descarga una vez a ~/.tcee/pdfium, y solo si
#   el usuario lo aprueba en la terminal («s»). Sin PDFium la app no abre ningún PDF: entonces no se instala.
# - MuPDF del iPad (scripts/instalar_mupdf_ios.sh 17.0 dispositivo): si no se puede, la app se fabrica sin guardar las marcas.
# - La firma, con la cuenta GRATUITA de Apple del usuario (su equipo personal de Xcode). En una carpeta temporal, un proyecto
#   mínimo de Xcode (las plantillas de app/ipad/firma) que xcodebuild fabrica con -allowProvisioningUpdates y
#   -allowProvisioningDeviceRegistration: así Xcode hace el certificado de desarrollo y el perfil de este iPad. De esa app se
#   sacan el perfil (embedded.mobileprovision) y sus derechos, y con ellos y la identidad «Apple Development» del llavero se
#   firma la app de swiftc: primero PDFium, después la app. El identificador, único por equipo: es.oposiciontcee.ipad.<equipo>.
#   Con la cuenta gratuita, la app deja de abrirse a los 7 días (se arregla lanzando otra vez la tarea) y no hay iCloud ni
#   notificaciones. Ni contraseñas ni claves: si falta algo en Xcode, el guion dice dónde arreglarlo.
# - El iPad, con devicectl (Xcode 15 o posterior), por cable o por wifi. Los PDF de sus Documentos con marcas guardadas en la
#   app no se pisan: las sumas de lo copiado se apuntan en el Mac (~/.tcee/ipad/dispositivo-copias.tsv).
# Registro de la tarea en main/app/.ipad-dispositivo.log (fuera de git); el de la app (Library/Logs/ipad.log, en el iPad), traído
# a ~/.tcee/ipad-dispositivo.log, y lo que dijo al caerse, a ~/.tcee/ipad-dispositivo-fallos.log. Claude los lee por el puente.
# Lo que no se ha podido ver sin un Mac (lo que contestan devicectl y xcodebuild de Xcode 27), marcado [Probable] o
# [Suposición]: el guion mira la salida, prueba la otra forma y, si nada vale, lo explica. Pruebas: app/pruebas/ipad_dispositivo.sh.
# Uso (desde la carpeta TCEE): bash main/scripts/instalar_ipad_dispositivo.sh

MAIN="$(cd "$(dirname "$0")/.." && pwd)"
TCEE="$(cd "$MAIN/.." && pwd)"
VISOR="$MAIN/app/mac/Visor"
FUENTE="$MAIN/app/ipad"
REGISTRO="$MAIN/app/.ipad-dispositivo.log"
mkdir -p "$MAIN/app"
exec > >(tee "$REGISTRO") 2>&1

ID_BASE="es.oposiciontcee.ipad"                 # el del simulador; en el iPad, con el equipo detrás (paso 4)
MINIMO="17.0"                                   # iPadOS mínimo (Info.plist, MinimumOSVersion)
ESPERA="${TCEE_IPAD_ESPERA:-6}"                 # segundos que se mira si la app sigue abierta (las pruebas los bajan)
CARPETA_IPAD="$HOME/.tcee/ipad"
COPIAS="$CARPETA_IPAD/dispositivo-copias.tsv"   # iPad, app, PDF y la suma de la copia que se puso
PERFILES="$CARPETA_IPAD/firma"                  # el último perfil bueno de cada identificador, por si Xcode no puede hacer otro
REGISTRO_APP="$HOME/.tcee/ipad-dispositivo.log"
FALLOS_APP="$HOME/.tcee/ipad-dispositivo-fallos.log"
PLISTBUDDY="$(command -v PlistBuddy 2>/dev/null)"; [ -n "$PLISTBUDDY" ] || PLISTBUDDY="/usr/libexec/PlistBuddy"

fallo() { echo ""; echo "❌ $1"; echo "   (Registro completo en main/app/.ipad-dispositivo.log: Claude puede leerlo.)"; exit 1; }
suma() { shasum -a 256 "$1" 2>/dev/null | cut -d' ' -f1; }
bytes() { wc -c < "$1" 2>/dev/null | tr -d ' '; }
casa() { printf '%s' "${1/#$HOME/~}"; }
campo() { printf '%s' "$1" | cut -f"$2"; }                       # el campo N de un renglón con tabuladores
sin_guion() { [ "$1" = "-" ] || printf '%s' "$1"; }             # el ayudante escribe «-» en los campos vacíos
dice() { grep -qiE "$1" "$2" 2>/dev/null; }                     # dice PATRÓN FICHERO: lo que contestó una orden lo dice
# un texto para un plist (& < >) y, después, para la sustitución de sed (| & \)
para_plist() { printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' | sed 's/[|&\\]/\\&/g'; }

echo "Instalar la app TCEE en el iPad · $(date '+%d/%m/%Y %H:%M')"
echo "Carpeta TCEE: $TCEE"
echo "macOS $(sw_vers -productVersion 2>/dev/null) · $(uname -m)"

TMP="$(mktemp -d "${TMPDIR:-/tmp}/tcee-ipad-dispositivo.XXXXXX")" || fallo "No se pudo crear una carpeta temporal."
trap 'rm -rf "$TMP"' EXIT

# con_limite SEGUNDOS ORDEN…: la orden, sin leer de la terminal (la respuesta a la descarga es solo para read), y parada si
# pasa de SEGUNDOS (devuelve 124). Por si devicectl o xcodebuild se quedan esperando al iPad. El vigilante acaba solo, como
# mucho un segundo después de la orden, sin que nadie lo mate (así bash no escribe «Terminated»).
con_limite() {
  local limite="$1" marca="$TMP/limite.$RANDOM$RANDOM"
  shift
  "$@" < /dev/null &
  local pid=$!
  ( exec > /dev/null 2>&1
    s=0
    while kill -0 "$pid" 2>/dev/null; do
      if [ "$s" -ge "$limite" ]; then : > "$marca"; kill "$pid"; sleep 2; kill -9 "$pid"; exit 0; fi
      sleep 1; s=$((s + 1))
    done ) &
  wait "$pid"
  local r=$?
  if [ -f "$marca" ]; then echo "(Pasaron $limite s sin acabar: lo he parado.)"; return 124; fi
  return $r
}

# El ayudante: lee con el python3 del sistema (sin nada de fuera) el JSON de devicectl, las preferencias de Xcode y el perfil.
# Escribe renglones con campos separados por tabuladores, con «-» en los vacíos (para cut).
AYUDA="$TMP/ayuda.py"
cat > "$AYUDA" <<'AYUDA_PY'
import datetime, hashlib, json, plistlib, re, sys, urllib.parse


def leer_json(ruta):
    try:
        with open(ruta, 'rb') as f:
            return json.load(f)
    except Exception:
        return None


def leer_plist(ruta):
    try:
        with open(ruta, 'rb') as f:
            return plistlib.load(f)
    except Exception:
        return None


def dentro(x, vistos=None):
    """Todos los diccionarios de x, también los de dentro (cada uno una vez, aunque se repita)"""
    if vistos is None:
        vistos = set()
    if isinstance(x, (dict, list)):
        if id(x) in vistos:
            return
        vistos.add(id(x))
    if isinstance(x, dict):
        yield x
        for v in x.values():
            yield from dentro(v, vistos)
    elif isinstance(x, list):
        for v in x:
            yield from dentro(v, vistos)


UID = getattr(plistlib, 'UID', None)


def desarchivar(a):
    """Un archivo de NSKeyedArchiver ($archiver, $objects, $top), como diccionarios y listas normales"""
    objetos = a.get('$objects') or []
    hechos = {}

    def res(v, hondo=0):
        if hondo > 60:
            return None
        if UID is not None and isinstance(v, UID):
            i = v.data
            if i in hechos:
                return hechos[i]
            o = objetos[i] if 0 <= i < len(objetos) else None
            if o == '$null':
                return None
            if isinstance(o, dict):
                if 'NS.keys' in o and 'NS.objects' in o:
                    d = {}
                    hechos[i] = d
                    for k, val in zip(o.get('NS.keys') or [], o.get('NS.objects') or []):
                        d[str(res(k, hondo + 1))] = res(val, hondo + 1)
                    return d
                if 'NS.objects' in o:
                    lista = []
                    hechos[i] = lista
                    lista.extend(res(val, hondo + 1) for val in o.get('NS.objects') or [])
                    return lista
                if 'NS.string' in o:
                    return o['NS.string']
                d = {}
                hechos[i] = d
                for k, val in o.items():
                    if k != '$class':
                        d[k] = res(val, hondo + 1)
                return d
            return o
        if isinstance(v, list):
            return [res(x, hondo + 1) for x in v]
        if isinstance(v, dict):
            return {k: res(x, hondo + 1) for k, x in v.items()}
        return v

    return {k: res(v) for k, v in (a.get('$top') or {}).items()}


def desplegar(x, capas=0):
    """x, con lo que va guardado dentro de un dato (un plist o un JSON en bytes, o un archivo de NSKeyedArchiver) ya abierto:
    Xcode guarda así algunas de sus preferencias [Probable]"""
    if isinstance(x, (bytes, bytearray)):
        if capas >= 3:
            return x
        b = bytes(x)
        try:
            return desplegar(plistlib.loads(b), capas + 1)
        except Exception:
            pass
        try:
            return desplegar(json.loads(b.decode('utf-8')), capas + 1)
        except Exception:
            return x
    if isinstance(x, dict):
        if x.get('$archiver') == 'NSKeyedArchiver' and isinstance(x.get('$objects'), list):
            return desplegar(desarchivar(x), capas + 1)
        return {k: desplegar(v, capas) for k, v in x.items()}
    if isinstance(x, list):
        return [desplegar(v, capas) for v in x]
    return x


def campo(x):
    t = '' if x is None else str(x)
    t = t.replace('\t', ' ').replace('\n', ' ').strip()
    return t if t else '-'


def aparatos(ruta, antes):
    """El iPad de devicectl list devices (jsonVersion 2: result.devices[], con hardwareProperties, deviceProperties y
    connectionProperties). Primero el de la otra vez, si está al alcance; luego, al alcance, emparejado, por cable, conectado"""
    datos = leer_json(ruta)
    if not isinstance(datos, dict):
        sys.exit(2)
    lista = (datos.get('result') or {}).get('devices') or []
    ipads, otros = [], []
    for d in lista:
        if not isinstance(d, dict):
            continue
        hw = d.get('hardwareProperties') or {}
        dp = d.get('deviceProperties') or {}
        cp = d.get('connectionProperties') or {}
        if str(hw.get('reality') or 'physical').lower() != 'physical':
            continue
        nombre = dp.get('name') or hw.get('marketingName') or d.get('identifier') or '?'
        modelo = hw.get('marketingName') or hw.get('productType') or ''
        clase = ' '.join(str(hw.get(k) or '') for k in ('deviceType', 'marketingName', 'productType')).lower()
        if 'ipad' not in clase:
            otros.append(str(nombre) + (' (%s)' % modelo if modelo else ''))
            continue
        udid = str(hw.get('udid') or '')
        ident = str(d.get('identifier') or '')
        tunel = str(cp.get('tunnelState') or '')
        alcance = tunel.lower() != 'unavailable'      # [Probable] «disconnected»: al alcance, aún sin túnel abierto
        previo = bool(antes) and antes in (udid, ident)
        clave = (previo and alcance, alcance, cp.get('pairingState') == 'paired',
                 cp.get('transportType') == 'wired', tunel == 'connected')
        ipads.append((clave, [udid, ident, nombre, modelo, dp.get('osVersionNumber'), cp.get('pairingState'), tunel,
                              cp.get('transportType'), dp.get('developerModeStatus'), dp.get('ddiServicesAvailable')]))
    if not ipads:
        print('\t'.join(['ninguno', campo(', '.join(otros))]))
        return
    ipads.sort(key=lambda x: x[0], reverse=True)
    print('\t'.join(['ipad'] + [campo(v) for v in ipads[0][1]] + [str(len(ipads))]))


CLAVES_EQUIPO = ('teamID', 'teamId', 'teamIdentifier', 'TeamIdentifier', 'TeamID')


def equipo_de(d):
    for k in CLAVES_EQUIPO:
        v = d.get(k)
        if isinstance(v, list) and v:
            v = v[0]
        if isinstance(v, str) and re.fullmatch(r'[A-Z0-9]{10}', v):
            return v
    return None


def equipos(ruta):
    """Los equipos de las cuentas de Xcode (defaults export com.apple.dt.Xcode; IDEProvisioningTeams o
    IDEProvisioningTeamByIdentifier [Probable]: se busca cualquier diccionario con teamID, teamIdentifier o TeamIdentifier,
    también dentro de datos guardados, por si cambia de sitio o de forma): equipo, nombre, gratuito (1/0) y tipo"""
    datos = leer_plist(ruta)
    if datos is None:
        return
    vistos = set()
    for d in dentro(desplegar(datos)):
        eq = equipo_de(d)
        if not eq or eq in vistos:
            continue
        vistos.add(eq)
        tipo = str(d.get('teamType') or d.get('TeamType') or '')
        nombre = d.get('teamName') or d.get('TeamName') or d.get('name') or ''
        libre = d.get('isFreeProvisioningTeam')
        gratis = (libre in (True, 1) or str(libre).lower() in ('1', 'yes', 'true') or 'personal' in tipo.lower()
                  or 'personal team' in str(nombre).lower())
        print('\t'.join([eq, campo(nombre), '1' if gratis else '0', campo(tipo)]))


def equipos_perfiles(rutas):
    """Los equipos de los perfiles de Xcode en el disco (ya descifrados con security cms -D): equipo y nombre"""
    vistos = set()
    for r in rutas:
        datos = leer_plist(r)
        if not isinstance(datos, dict):
            continue
        eq = equipo_de(datos)
        if not eq or eq in vistos:
            continue
        vistos.add(eq)
        print('\t'.join([eq, campo(datos.get('TeamName'))]))


def enmascarar(clave):
    """Un trozo del nombre de una clave, sin correos ni identificadores"""
    s = str(clave)
    if '@' in s:
        return '<correo>'
    if re.fullmatch(r'[0-9A-Fa-f-]{16,}', s):
        return '<identificador>'
    if re.fullmatch(r'[A-Z0-9]{10}', s):
        return '<10 letras y cifras>'
    return s if len(s) <= 80 else s[:77] + '...'


def que_es(v):
    if isinstance(v, bool):
        return 'sí o no'
    if isinstance(v, (int, float)):
        return 'número'
    if isinstance(v, str):
        return 'texto de %d%s' % (len(v), ', como un equipo' if re.fullmatch(r'[A-Z0-9]{10}', v) else '')
    if isinstance(v, (bytes, bytearray)):
        return 'datos de %d bytes' % len(v)
    if isinstance(v, dict):
        return 'diccionario de %d' % len(v)
    if isinstance(v, list):
        return 'lista de %d' % len(v)
    return type(v).__name__


def claves(ruta):
    """Para el registro, cuando no se encuentra el equipo: los nombres de las claves de las preferencias de Xcode que hablan
    de equipos, cuentas o perfiles, y qué hay en ellas (nunca los valores; sin correos ni identificadores)"""
    datos = leer_plist(ruta)
    if datos is None:
        print('(no he podido leer las preferencias de Xcode)')
        return
    salida, vistos = [], set()

    def andar(x, camino, hondo, abajo):
        if hondo > 14 or len(salida) >= 40 or id(x) in vistos:
            return
        if isinstance(x, dict):
            vistos.add(id(x))
            for k, v in x.items():
                c = camino + [enmascarar(k)]
                habla = bool(re.search(r'team|account|provision|apple ?id|signing', str(k), re.I))
                if habla or abajo > 0:
                    salida.append('.'.join(c) + ': ' + que_es(v))
                andar(v, c, hondo + 1, 2 if habla else max(abajo - 1, 0))
        elif isinstance(x, list):
            vistos.add(id(x))
            for i, v in enumerate(x[:6]):
                andar(v, camino + ['[%d]' % i], hondo + 1, abajo)

    andar(desplegar(datos), [], 0, 0)
    print('%d claves en lo más alto de las preferencias de Xcode' % (len(datos) if isinstance(datos, dict) else 0))
    for s in salida or ['ninguna habla de equipos, cuentas ni perfiles']:
        print(s)


def perfil(ruta, udid):
    """Lo que hace falta del perfil (el plist de security cms -D): equipo, a qué app vale, si lleva este iPad, hasta cuándo,
    las huellas SHA-1 de sus certificados, su nombre y cuántos días dura"""
    p = leer_plist(ruta)
    if not isinstance(p, dict):
        sys.exit(2)
    derechos = p.get('Entitlements') or {}
    eqs = p.get('TeamIdentifier') or []
    print('equipo=' + campo(eqs[0] if eqs else ''))
    print('aplicacion=' + campo(derechos.get('application-identifier')))
    dispositivos = [str(x).upper() for x in (p.get('ProvisionedDevices') or [])]
    if p.get('ProvisionsAllDevices'):
        con = '1'
    elif not udid:
        con = '?'
    else:
        con = '1' if udid.upper() in dispositivos else '0'
    print('con_ipad=' + con)
    caduca = p.get('ExpirationDate')
    if isinstance(caduca, datetime.datetime):
        if caduca.tzinfo is None:
            caduca = caduca.replace(tzinfo=datetime.timezone.utc)
        print('caduca_ts=%d' % int(caduca.timestamp()))
        print('caduca=' + caduca.astimezone().strftime('%d/%m/%Y a las %H:%M'))
    else:
        print('caduca_ts=0')
        print('caduca=-')
    huellas = [hashlib.sha1(bytes(c)).hexdigest().upper() for c in (p.get('DeveloperCertificates') or [])
               if isinstance(c, (bytes, bytearray))]
    print('certificados=' + campo(','.join(huellas)))
    print('nombre=' + campo(p.get('Name')))
    print('dias=' + campo(p.get('TimeToLive')))


def identidad(ruta, lista):
    """De security find-identity -v -p codesigning, la primera identidad cuyo certificado está en el perfil (por su huella
    SHA-1: así no hay dudas aunque haya dos con el mismo nombre), mejor una «Apple Development»"""
    quiero = [c.strip().upper() for c in lista.split(',') if re.fullmatch(r'[0-9A-Fa-f]{40}', c.strip())]
    try:
        lineas = open(ruta, encoding='utf-8', errors='replace').read().splitlines()
    except Exception:
        lineas = []
    hallados = []
    for linea in lineas:
        m = re.match(r'\s*\d+\)\s+([0-9A-Fa-f]{40})\s+"(.*)"\s*$', linea)
        if m and m.group(1).upper() in quiero:
            hallados.append((m.group(1).upper(), m.group(2)))
    hallados.sort(key=lambda x: 0 if x[1].startswith('Apple Development') else 1)
    if hallados:
        print('\t'.join([hallados[0][0], campo(hallados[0][1])]))


def normal(v):
    t = v.strip()
    if t.startswith('file://'):
        t = urllib.parse.unquote(urllib.parse.urlparse(t).path)
    m = re.search(r'/Containers/Data/Application/[^/]+/(.*)$', t)
    if m:
        t = m.group(1)
    return t.strip('/')


def ficheros(ruta, modo):
    """Los PDF que hay en Documents, de devicectl device info files [Suposición: la forma del JSON no se ha visto; se busca
    relativePath, path, name o url en cada diccionario]. modo «documentos»: la lista de Documents (--subdirectory); «todo»:
    la del contenedor entero, que solo vale si se ve que ha mirado dentro de las carpetas (si no, sale con 3)"""
    datos = leer_json(ruta)
    if not isinstance(datos, dict):
        sys.exit(2)
    salida = (datos.get('info') or {}).get('outcome')
    if salida and str(salida).lower() != 'success':
        sys.exit(2)
    rutas = []
    for d in dentro(datos.get('result', datos)):
        for k in ('relativePath', 'path', 'name', 'url'):
            v = d.get(k)
            if isinstance(v, str) and v.strip():
                rutas.append(normal(v))
                break
    if modo == 'todo' and not any('/' in r for r in rutas):
        sys.exit(3)
    pdfs = set()
    for r in rutas:
        partes = [p for p in r.split('/') if p and p != '.']
        if partes and partes[0] == 'Documents':
            partes = partes[1:]
        elif modo == 'todo':
            continue
        if len(partes) == 1 and partes[0].lower().endswith('.pdf'):
            pdfs.add(partes[0])
    for n in sorted(pdfs):
        print(n)


def pid(ruta):
    datos = leer_json(ruta)
    if not isinstance(datos, dict):
        return
    for d in dentro(datos.get('result', datos)):
        v = d.get('processIdentifier')
        if isinstance(v, int) and v > 0:
            print(v)
            return


def vivo(ruta, numero):
    """«si» si la app sigue entre los procesos del iPad (devicectl device info processes), por su número o por su programa"""
    datos = leer_json(ruta)
    if not isinstance(datos, dict):
        sys.exit(2)
    for d in dentro(datos.get('result', datos)):
        p = d.get('processIdentifier')
        exe = urllib.parse.unquote(str(d.get('executable') or ''))
        if (numero and str(p) == numero) or re.search(r'/TCEE\.app/TCEE$', exe):
            print('si')
            return
    print('no')


orden, args = sys.argv[1], sys.argv[2:]
if orden == 'aparatos':
    aparatos(args[0], args[1] if len(args) > 1 else '')
elif orden == 'equipos':
    equipos(args[0])
elif orden == 'equipos_perfiles':
    equipos_perfiles(args)
elif orden == 'claves':
    claves(args[0])
elif orden == 'perfil':
    perfil(args[0], args[1] if len(args) > 1 else '')
elif orden == 'identidad':
    identidad(args[0], args[1] if len(args) > 1 else '')
elif orden == 'ficheros':
    ficheros(args[0], args[1])
elif orden == 'pid':
    pid(args[0])
elif orden == 'vivo':
    vivo(args[0], args[1] if len(args) > 1 else '')
AYUDA_PY

# Lo que se dice en más de un sitio
TEXTO_CUENTA="Xcode no tiene tu cuenta de Apple, o no la tiene al día. Abre Xcode y ve a Xcode › Settings › Apple Accounts
   (en un Xcode anterior al 26 se llama Xcode › Settings › Accounts). Si tu cuenta no está, pulsa «+», elige «Apple Account»
   y entra con ella (la gratuita vale); si está, elígela y, si lo pide, vuelve a entrar. Después, vuelve a lanzar esta tarea.
   (La contraseña se escribe solo en Xcode: esta tarea nunca la pide.)"
# Dónde mira Xcode los aparatos: Device Hub desde Xcode 27 (Xcode › Open Developer Tool › Device Hub, «Managing your
# simulated and physical devices in Device Hub»); antes, Window › Devices and Simulators. Se pone al saber la versión (paso 1).
DEVICE_HUB="Xcode › Open Developer Tool › Device Hub (en un Xcode anterior al 27, Window › Devices and Simulators)"
modo_apagado() {
  fallo "El iPad «${NOMBRE_IPAD}» tiene apagado el Modo de desarrollador, que hace falta para abrir una app tuya. En el iPad,
   cierra Ajustes del todo y vuelve a abrirlo; entra en Privacidad y seguridad y baja hasta el final: Modo de desarrollador.
   Actívalo y pulsa «Reiniciar». Cuando vuelva a encenderse, desbloquéalo y pulsa «Activar». (La opción solo sale con el
   iPad emparejado: si no la ves, con el iPad conectado y desbloqueado, abre Xcode, ve a ${DEVICE_HUB}, elige
   el iPad y, si sale el botón «Pair», púlsalo.) Después, vuelve a lanzar esta tarea."
}
confiar_en_mac() {
  fallo "El iPad «${NOMBRE_IPAD}» no está emparejado con este Mac para instalar apps tuyas («Confiar» no basta). Hazlo una vez
   con Xcode: con el iPad conectado por cable y desbloqueado, abre Xcode y ve a ${DEVICE_HUB}. Elige el iPad
   en la columna de la izquierda y haz lo que diga a la derecha: si sale el botón «Pair», púlsalo, y en el iPad pulsa
   «Confiar» y escribe su código. Si el iPad no sale ahí, desconecta el cable, reinicia el iPad y vuelve a conectarlo
   desbloqueado. Después, vuelve a lanzar esta tarea."
}
bloqueado() {
  fallo "$1 Desbloquea el iPad (y déjalo desbloqueado mientras acaba la tarea) y vuelve a lanzar esta tarea${2:+ $2}."
}
preparando() {
  fallo "Xcode aún está preparando el iPad para instalar apps tuyas. Deja el iPad conectado y desbloqueado, abre Xcode, ve a
   ${DEVICE_HUB}, elige el iPad y espera a que acabe (sale sin avisos). Después, vuelve a lanzar esta
   tarea."
}

# 1) Xcode con el SDK del iPad (iphoneos), xcodebuild y devicectl. Las herramientas de la línea de órdenes no bastan. Si
#    xcode-select apunta a otras, se usa el Xcode de Aplicaciones solo para esta tarea (DEVELOPER_DIR), sin cambiar nada del Mac.
sdk_ipad() { xcrun --sdk iphoneos --show-sdk-path 2>"$TMP/xcrun.txt"; }
SDK=""
if [ -n "${DEVELOPER_DIR:-}" ] || xcode-select -p >/dev/null 2>&1; then SDK="$(sdk_ipad)"; fi
if [ -z "$SDK" ] && [ -z "${DEVELOPER_DIR:-}" ]; then
  for X in /Applications/Xcode.app "$HOME/Applications/Xcode.app" /Applications/Xcode*.app "$HOME/Applications"/Xcode*.app; do
    [ -d "$X/Contents/Developer" ] || continue
    export DEVELOPER_DIR="$X/Contents/Developer"
    SDK="$(sdk_ipad)"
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
  fallo "No encuentro Xcode con el SDK del iPad. Instala Xcode desde la App Store (las herramientas de la línea de órdenes no
   bastan), ábrelo una vez y vuelve a lanzar esta tarea."
fi
SWIFTC="$(xcrun --sdk iphoneos --find swiftc 2>/dev/null)"
[ -n "$SWIFTC" ] || fallo "Xcode está, pero sin el compilador de Swift para el iPad (swiftc)."
XCODEBUILD="$(xcrun --find xcodebuild 2>/dev/null)"
[ -n "$XCODEBUILD" ] || fallo "Xcode está, pero sin xcodebuild, que hace falta para la firma."
xcrun --find devicectl >/dev/null 2>&1 || fallo "Este Xcode no trae devicectl, que habla con el iPad (hace falta Xcode 15 o
   posterior). Actualiza Xcode desde la App Store y vuelve a lanzar esta tarea."
SDK_VERSION="$(xcrun --sdk iphoneos --show-sdk-version 2>/dev/null)"
echo "Xcode: $("$XCODEBUILD" -version 2>/dev/null < /dev/null | head -2 | tr '\n' ' ')"
XCODE_MAYOR="$("$XCODEBUILD" -version 2>/dev/null < /dev/null | head -1 | sed -n 's/^Xcode \([0-9][0-9]*\).*/\1/p')"
if [ -n "$XCODE_MAYOR" ] && [ "$XCODE_MAYOR" -ge 27 ] 2>/dev/null; then
  DEVICE_HUB="Xcode › Open Developer Tool › Device Hub"
elif [ -n "$XCODE_MAYOR" ]; then
  DEVICE_HUB="Window › Devices and Simulators"
fi
echo "Compilador: $SWIFTC ($("$SWIFTC" --version 2>&1 < /dev/null | head -1))"
echo "SDK del iPad: $SDK ($SDK_VERSION)"
command -v python3 >/dev/null 2>&1 || fallo "Falta python3, que traen las herramientas de Xcode (sirve para leer lo que dicen el
   iPad y Xcode). Abre Xcode una vez y vuelve a lanzar esta tarea."

# 2) El iPad (devicectl list devices). Para instalar apps tuyas no basta con «Confiar» (eso deja al Mac ver el iPad, nada
#    más): el iPad tiene que estar emparejado con el Mac para desarrollar, que es otro paso, el botón «Pair» de Device Hub.
#    Si no lo está, se empareja aquí con «devicectl manage pair», que es lo que dice Apple para los aparatos conectados por
#    cable («Interacting with devices using the command line»), y se vuelve a mirar. Hasta emparejarlo, el iPad no enseña
#    el Modo de desarrollador en Ajustes («Pairing turns on access to Developer Mode on the device»). Si no está, no se deja
#    emparejar, no está al alcance o tiene apagado el Modo de desarrollador, se dice qué hacer y no se fabrica nada. Lo que
#    contesta devicectl del iPad queda en el registro, para Claude.
buscar_ipad() {   # buscar_ipad [el de la otra vez]: UDID, IDENT, NOMBRE_IPAD, MODELO, SISTEMA_IPAD, EMPAREJADO, TUNEL…
  rm -f "$TMP/aparatos.json"
  con_limite 120 xcrun devicectl list devices --json-output "$TMP/aparatos.json" > "$TMP/devicectl.txt" 2>&1
  R=$?
  if [ $R -ne 0 ] || [ ! -s "$TMP/aparatos.json" ]; then
    cat "$TMP/devicectl.txt"
    fallo "No puedo preguntar a este Mac por el iPad (xcrun devicectl). Abre Xcode una vez, deja que acabe de instalar lo que
   pida y vuelve a lanzar esta tarea."
  fi
  ELEGIDO="$(python3 "$AYUDA" aparatos "$TMP/aparatos.json" "${1:-}")"
  if [ -z "$ELEGIDO" ]; then
    head -c 2000 "$TMP/aparatos.json"; echo ""
    fallo "No entiendo lo que contesta devicectl sobre los aparatos (justo encima). Díselo a Claude."
  fi
  if [ "$(campo "$ELEGIDO" 1)" != "ipad" ]; then
    OTROS="$(sin_guion "$(campo "$ELEGIDO" 2)")"
    fallo "No veo ningún iPad conectado a este Mac${OTROS:+ (veo: ${OTROS})}. Conéctalo con el cable, desbloquéalo y, si
   pregunta «¿Confiar en este ordenador?», pulsa «Confiar» y escribe su código. Después, vuelve a lanzar esta tarea."
  fi
  UDID="$(sin_guion "$(campo "$ELEGIDO" 2)")"
  IDENT="$(sin_guion "$(campo "$ELEGIDO" 3)")"
  NOMBRE_IPAD="$(sin_guion "$(campo "$ELEGIDO" 4)")"
  MODELO="$(sin_guion "$(campo "$ELEGIDO" 5)")"
  SISTEMA_IPAD="$(sin_guion "$(campo "$ELEGIDO" 6)")"
  EMPAREJADO="$(sin_guion "$(campo "$ELEGIDO" 7)")"
  TUNEL="$(sin_guion "$(campo "$ELEGIDO" 8)")"
  TRANSPORTE="$(sin_guion "$(campo "$ELEGIDO" 9)")"
  MODO_DES="$(sin_guion "$(campo "$ELEGIDO" 10)")"
  CUANTOS="$(campo "$ELEGIDO" 12)"
  DEV="${IDENT:-$UDID}"                         # para devicectl (admite su identificador o el UDID); xcodebuild, el UDID
  [ -n "$DEV" ] || fallo "devicectl ve un iPad, pero sin identificador. Díselo a Claude."
  case "$TRANSPORTE" in
    wired) POR="por cable" ;;
    localNetwork|network) POR="por wifi" ;;
    *) POR="conectado${TRANSPORTE:+ (${TRANSPORTE})}" ;;
  esac
  VARIOS=""; [ "${CUANTOS:-1}" -gt 1 ] 2>/dev/null && VARIOS=" (hay ${CUANTOS} iPad: uso este)"
  return 0
}
estado_ipad() {   # lo que dice devicectl del iPad, para el registro (Claude lo lee si algo falla)
  echo "   Según devicectl: emparejado «${EMPAREJADO:-?}», conexión «${TUNEL:-?}», Modo de desarrollador «${MODO_DES:-?}»."
}
emparejar() {     # devicectl manage pair, como el botón «Pair» de Device Hub: el iPad pregunta «Confiar» y su código
  echo ""
  echo "El iPad aún no está emparejado con este Mac para instalar apps tuyas. «Confiar» no basta: falta otro paso, el botón"
  echo "   «Pair» de Xcode, y lo doy yo ahora. Deja el iPad desbloqueado y mira su pantalla: si pregunta «¿Confiar en este"
  echo "   ordenador?», pulsa «Confiar» y escribe su código. Espero hasta 3 minutos."
  con_limite 180 xcrun devicectl manage pair --device "$DEV" > "$TMP/emparejar.txt" 2>&1
  local r=$?
  if [ $r -ne 0 ] && [ $r -ne 124 ] && dice "unknown option|unexpected argument|unrecognized|usage:" "$TMP/emparejar.txt"; then
    echo "   (Este devicectl no entiende «--device» al emparejar: lo pruebo sin él.)"
    con_limite 180 xcrun devicectl manage pair > "$TMP/emparejar.txt" 2>&1
    r=$?
  fi
  [ -s "$TMP/emparejar.txt" ] && sed 's/^/   /' "$TMP/emparejar.txt" | tail -n 12
  [ $r -eq 0 ] || echo "   (devicectl manage pair acabó con el código ${r}.)"
  return 0
}

echo ""
echo "Buscando el iPad…"
buscar_ipad "$(cat "$CARPETA_IPAD/dispositivo" 2>/dev/null)"
echo "iPad: «${NOMBRE_IPAD}»${MODELO:+ (${MODELO})}, iPadOS ${SISTEMA_IPAD:-?}, ${POR}${VARIOS}."
estado_ipad
if [ "$EMPAREJADO" != "paired" ]; then
  emparejar
  for VEZ in 1 2 3; do                          # lo nuevo puede tardar unos segundos en verse en la lista
    buscar_ipad "${UDID:-$IDENT}"
    [ "$EMPAREJADO" = "paired" ] && break
    [ "$VEZ" = 3 ] || sleep $(( ESPERA > 0 ? 3 : 0 ))
  done
  estado_ipad
  [ "$EMPAREJADO" = "paired" ] || confiar_en_mac
  echo "Emparejado con este Mac."
fi
if [ "$(printf '%s' "$TUNEL" | tr '[:upper:]' '[:lower:]')" = "unavailable" ]; then
  fallo "El iPad «${NOMBRE_IPAD}» no está al alcance ahora: estaba emparejado con este Mac, pero no lo encuentro. Conéctalo
   con el cable y desbloquéalo (o, si lo has usado sin cable, enciéndelo, desbloquéalo y que esté en la misma wifi que el
   Mac). Después, vuelve a lanzar esta tarea."
fi
[ "$MODO_DES" = "disabled" ] && modo_apagado
mkdir -p "$CARPETA_IPAD"
printf '%s\n' "${UDID:-$DEV}" > "$CARPETA_IPAD/dispositivo"
echo "Si tienes la app TCEE abierta en el iPad con marcas sin guardar, vuelve ahora a su lista de PDF (así se guardan):"
echo "al instalar la nueva, la app se cierra."

# 3) PDFium para el iPad (main/VISOR.md §10 y §13), en ~/.tcee/pdfium/<versión>-ios-device-arm64/, como el del simulador:
#    si su biblioteca no está o no es la apuntada, se saca del paquete de esa carpeta; si tampoco está el paquete, se descarga
#    una vez de GitHub (bblanchon/pdfium-binaries), solo si el usuario dice «s», y se comprueban su tamaño y su suma. La suma
#    de la biblioteca de dentro se apunta la primera vez (biblioteca.sha256) hasta que Claude la fije en pdfium.conf. Sin
#    PDFium la app no podría abrir ningún PDF: entonces se para aquí, sin tocar el iPad.
[ -f "$FUENTE/pdfium.conf" ] || fallo "Falta app/ipad/pdfium.conf (la versión de PDFium del iPad). Díselo a Claude."
VERSION_MAC="$(. "$MAIN/app/mac/pdfium.conf" 2>/dev/null; printf '%s' "${PDFIUM_VERSION:-}")"
# shellcheck source=../app/ipad/pdfium.conf
. "$FUENTE/pdfium.conf"
[ -n "${PDFIUM_PAQUETE_IPAD:-}" ] && [ -n "${PDFIUM_BYTES_IPAD:-}" ] && [ -n "${PDFIUM_SHA256_IPAD:-}" ] \
  || fallo "app/ipad/pdfium.conf no dice el paquete de PDFium del iPad, su tamaño o su suma. Díselo a Claude."
if [ -n "$VERSION_MAC" ] && [ "$VERSION_MAC" != "$PDFIUM_VERSION" ]; then
  echo "Aviso: el PDFium del iPad ($PDFIUM_VERSION) no es el del Mac ($VERSION_MAC). Funciona igual, pero díselo a Claude."
fi
DIR="$HOME/.tcee/pdfium/${PDFIUM_VERSION//\//-}-ios-device-arm64"
mkdir -p "$DIR"
PAQ="$DIR/$PDFIUM_PAQUETE_IPAD"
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
pedir_descarga() {   # solo con el visto bueno del usuario, en la terminal; si no, se para aquí
  local mb r=""
  mb="$(awk -v b="$PDFIUM_BYTES_IPAD" 'BEGIN { printf "%.1f", b / 1048576 }' | tr . ,)"
  echo ""
  echo "Hace falta PDFium para el iPad, y aún no está en este Mac."
  echo "   Qué es: la biblioteca que dibuja los PDF en la app (la misma que usan la Mesa del Mac y el simulador del iPad), en"
  echo "   su versión para el iPad de verdad."
  echo "   De dónde: github.com/bblanchon/pdfium-binaries, versión $PDFIUM_VERSION (la misma que el simulador), el paquete"
  echo "   $PDFIUM_PAQUETE_IPAD."
  echo "   Cuánto ocupa: $mb MB ($PDFIUM_BYTES_IPAD bytes). Antes de usarlo se comprueban su tamaño y su suma (sha256)."
  if [ ! -t 0 ]; then
    fallo "No puedo preguntarte si lo descargo: esta tarea no se está viendo en una terminal. Lánzala desde VS Code (menú
   Terminal › Ejecutar tarea… › «Instalar la app en el iPad») y, cuando pregunte, escribe s y pulsa Intro. No he
   descargado nada ni he tocado el iPad."
  fi
  printf '   ¿Lo descargo? Escribe s y pulsa Intro: '
  read -r -t 900 r
  echo ""
  echo "   Respuesta: «${r}»"
  case "$r" in s|S|si|Si|SI|sí|Sí|SÍ) return 0 ;; esac
  fallo "No he descargado PDFium (no has escrito «s»). Sin él, la app del iPad no puede abrir ningún PDF, así que no la
   instalo y no he tocado el iPad. Para seguir: vuelve a lanzar la tarea «Instalar la app en el iPad» y, cuando pregunte,
   escribe s y pulsa Intro."
}
ESPERADA="${PDFIUM_SHA256_BIBLIOTECA_IPAD:-}"
[ -n "$ESPERADA" ] || ESPERADA="$(cat "$DIR/biblioteca.sha256" 2>/dev/null)"
BIB="$(biblioteca)"
if [ -z "$BIB" ] || [ -z "$ESPERADA" ] || [ "$(suma "$BIB")" != "$ESPERADA" ]; then
  [ -n "$BIB" ] && [ -n "$ESPERADA" ] && echo "PDFium: la biblioteca de $(casa "$DIR") no cumple su suma; la saco otra vez del paquete."
  if [ "$(suma "$PAQ")" != "$PDFIUM_SHA256_IPAD" ]; then
    pedir_descarga
    echo "Descargando PDFium para el iPad ($PDFIUM_PAQUETE_IPAD) de github.com/bblanchon/pdfium-binaries…"
    rm -f "$PAQ.parcial"
    if ! curl -fsSL --max-time 300 -o "$PAQ.parcial" "$PDFIUM_URL_BASE/$PDFIUM_PAQUETE_IPAD"; then
      rm -f "$PAQ.parcial"
      fallo "No se pudo descargar PDFium (¿sin conexión?). Comprueba que el Mac tiene internet y vuelve a lanzar esta tarea. No
   he tocado el iPad."
    fi
    TAM="$(bytes "$PAQ.parcial")"
    S="$(suma "$PAQ.parcial")"
    echo "Descargado: $TAM bytes, sha256 $S"
    if [ "$TAM" != "$PDFIUM_BYTES_IPAD" ] || [ "$S" != "$PDFIUM_SHA256_IPAD" ]; then
      rm -f "$PAQ.parcial"
      fallo "Lo descargado no es el paquete que dice app/ipad/pdfium.conf ($PDFIUM_BYTES_IPAD bytes, sha256 $PDFIUM_SHA256_IPAD):
   no lo uso. Díselo a Claude. No he tocado el iPad."
    fi
    mv -f "$PAQ.parcial" "$PAQ" || fallo "No se pudo guardar el paquete de PDFium en $(casa "$DIR")."
  fi
  rm -rf "$DIR/lib" "$DIR/include" "$DIR/licenses"
  tar -xzf "$PAQ" -C "$DIR" 2>&1 || fallo "No se pudo abrir el paquete de PDFium ($(casa "$PAQ")). Díselo a Claude."
  BIB="$(biblioteca)"
  [ -n "$BIB" ] || fallo "El paquete de PDFium no trae su biblioteca (lib/pdfium.framework ni lib/libpdfium.dylib). Díselo a Claude."
  if [ -z "${PDFIUM_SHA256_BIBLIOTECA_IPAD:-}" ]; then
    suma "$BIB" > "$DIR/biblioteca.sha256"
    ESPERADA="$(cat "$DIR/biblioteca.sha256")"
    echo "Sacado del paquete: la suma de su biblioteca ($(basename "$BIB"), $(bytes "$BIB") bytes) es $ESPERADA."
    echo "Queda apuntada en $(casa "$DIR")/biblioteca.sha256 (Claude la fijará en app/ipad/pdfium.conf)."
  fi
fi
[ "$(suma "$BIB")" = "$ESPERADA" ] || fallo "La biblioteca de PDFium del iPad no cumple su suma de app/ipad/pdfium.conf: no la uso.
   Díselo a Claude. No he tocado el iPad."
INC="$DIR/include"
[ -f "$INC/fpdfview.h" ] || INC="$DIR/lib/pdfium.framework/Headers"
[ -f "$INC/fpdfview.h" ] || fallo "El paquete de PDFium no trae sus cabeceras (include/fpdfview.h). Díselo a Claude."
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
else
  TIPO_PDFIUM="dylib"
  cp "$BIB" "$TMP/Frameworks/libpdfium.dylib"
  COPIA="$TMP/Frameworks/libpdfium.dylib"
  NOMBRE_ID="@rpath/libpdfium.dylib"
fi
ANTES_ID="$(otool -D "$COPIA" 2>/dev/null | sed -n 2p)"
if [ "$ANTES_ID" != "$NOMBRE_ID" ]; then
  install_name_tool -id "$NOMBRE_ID" "$COPIA" 2>&1
  echo "PDFium: su nombre de instalación era «${ANTES_ID}»; la copia de la app lleva «${NOMBRE_ID}»."
fi
# 0.61: un marco dentro de una app del iPad tiene que traer en su Info.plist su identificador, su programa, que es un marco,
# su versión, su plataforma y su iPadOS mínimo; si al de bblanchon le falta algo, se pone en la copia (nunca en ~/.tcee)
# [Suposición: el paquete del iPad no se ha abierto; el del simulador traía al menos CFBundleExecutable]
if [ "$TIPO_PDFIUM" = "framework" ]; then
  MARCO_PLIST="$TMP/Frameworks/pdfium.framework/Info.plist"
  MINOS="$(otool -l "$COPIA" 2>/dev/null | grep -A4 LC_BUILD_VERSION | sed -n 's/^ *minos *//p' | head -1)"
  [ -n "$MINOS" ] || MINOS="$MINIMO"
  [ -f "$MARCO_PLIST" ] || printf '<?xml version="1.0" encoding="UTF-8"?>\n<plist version="1.0"><dict/></plist>\n' > "$MARCO_PLIST"
  PUESTO=""
  poner_en_marco() {   # poner_en_marco CLAVE TIPO VALOR: solo si le falta
    "$PLISTBUDDY" -c "Print :$1" "$MARCO_PLIST" >/dev/null 2>&1 && return 0
    if [ "$2" = "array" ]; then
      "$PLISTBUDDY" -c "Add :$1 array" -c "Add :$1:0 string $3" "$MARCO_PLIST" >/dev/null 2>&1
    else
      "$PLISTBUDDY" -c "Add :$1 $2 $3" "$MARCO_PLIST" >/dev/null 2>&1
    fi || fallo "No se pudo completar el Info.plist de PDFium ($1). Díselo a Claude."
    PUESTO="$PUESTO $1"
  }
  poner_en_marco CFBundleExecutable string "$(basename "$BIB")"
  poner_en_marco CFBundleIdentifier string "io.github.bblanchon.pdfium"
  poner_en_marco CFBundlePackageType string "FMWK"
  poner_en_marco CFBundleName string "pdfium"
  poner_en_marco CFBundleInfoDictionaryVersion string "6.0"
  poner_en_marco CFBundleShortVersionString string "$(printf '%s' "$PDFIUM_VERSION_LARGA" | cut -d. -f1-3)"
  poner_en_marco CFBundleVersion string "$(printf '%s' "$PDFIUM_VERSION_LARGA" | cut -d. -f1-3)"
  poner_en_marco CFBundleSupportedPlatforms array "iPhoneOS"
  poner_en_marco MinimumOSVersion string "$MINOS"
  [ -n "$PUESTO" ] && echo "PDFium: a su Info.plist le faltaba$PUESTO; se lo pongo en la copia de la app."
fi
ENLACE=(-I "$TMP/CPDFium" -Xlinker "$COPIA")
PDFIUM_LISTO=1
PDFIUM_TEXTO="$PDFIUM_VERSION_LARGA ($PDFIUM_VERSION)"
echo ""
echo "PDFium $PDFIUM_TEXTO para el iPad ($TIPO_PDFIUM), en $(casa "$DIR")"
otool -l "$COPIA" 2>/dev/null | grep -A4 LC_BUILD_VERSION | grep -E 'platform|minos|sdk' | sed 's/^ */   /'

# 4) La cuenta de Apple: su equipo, de las preferencias de Xcode (el personal, gratuito, si hay varios); si no, del OU del
#    certificado «Apple Development» del llavero; si no, de un perfil de Xcode del disco. Si en ~/.tcee/ipad/equipo hay uno,
#    ese. El identificador de la app en el iPad lleva el equipo detrás: con la cuenta gratuita, un identificador solo puede
#    ser de un equipo. Si no hay ninguno, el registro dice qué se ha mirado (sin valores) y la tarea, cómo hacer que Xcode
#    cree el certificado (la primera prueba, 24/12/2026: con Xcode 27 y la cuenta recién puesta, ni equipo en las
#    preferencias ni certificado).
security find-identity -v -p codesigning > "$TMP/identidades.txt" 2>/dev/null < /dev/null
: > "$TMP/equipos-xcode.txt"
: > "$TMP/equipos-certificados.txt"
if defaults export com.apple.dt.Xcode "$TMP/xcode.plist" >/dev/null 2>&1 < /dev/null && [ -s "$TMP/xcode.plist" ]; then
  python3 "$AYUDA" equipos "$TMP/xcode.plist" > "$TMP/equipos-xcode.txt" 2>/dev/null
fi
sed -n 's/^ *[0-9][0-9]*) [0-9A-Fa-f]\{40\} "\(.*\)"$/\1/p' "$TMP/identidades.txt" | grep -E '^(Apple Development|iPhone Developer):' \
  | sort -u > "$TMP/nombres.txt"
while read -r N || [ -n "$N" ]; do
  [ -n "$N" ] || continue
  OU="$(security find-certificate -c "$N" -p 2>/dev/null < /dev/null | openssl x509 -noout -subject 2>/dev/null \
    | sed -n 's/.*OU *= *\([A-Z0-9]\{10\}\).*/\1/p' | head -1)"
  [ -n "$OU" ] && printf '%s\t%s\n' "$OU" "$N" >> "$TMP/equipos-certificados.txt"
done < "$TMP/nombres.txt"
: > "$TMP/equipos-perfiles.txt"
mkdir -p "$TMP/perfiles"
N_PERFILES=0
for P in "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"/*.mobileprovision \
         "$HOME/Library/MobileDevice/Provisioning Profiles"/*.mobileprovision; do
  [ -f "$P" ] || continue
  N_PERFILES=$((N_PERFILES + 1))
  [ "$N_PERFILES" -le 40 ] || break
  security cms -D -i "$P" > "$TMP/perfiles/$N_PERFILES.plist" 2>/dev/null < /dev/null || rm -f "$TMP/perfiles/$N_PERFILES.plist"
done
if ls "$TMP/perfiles"/*.plist >/dev/null 2>&1; then
  python3 "$AYUDA" equipos_perfiles "$TMP/perfiles"/*.plist > "$TMP/equipos-perfiles.txt" 2>/dev/null
fi
EQUIPO=""
NOMBRE_EQUIPO=""
echo ""
if [ -s "$CARPETA_IPAD/equipo" ]; then
  EQUIPO="$(tr -d '[:space:]' < "$CARPETA_IPAD/equipo")"
  printf '%s' "$EQUIPO" | grep -qE '^[A-Z0-9]{10}$' \
    || fallo "~/.tcee/ipad/equipo dice «${EQUIPO}», que no es un equipo de Apple (10 letras y cifras). Díselo a Claude."
  NOMBRE_EQUIPO="$(sin_guion "$(awk -F'\t' -v e="$EQUIPO" '$1 == e { print $2; exit }' "$TMP/equipos-xcode.txt")")"
  echo "Equipo de desarrollo: $EQUIPO${NOMBRE_EQUIPO:+ («${NOMBRE_EQUIPO}»)}, el de ~/.tcee/ipad/equipo."
else
  N_XCODE="$(grep -c . "$TMP/equipos-xcode.txt")"
  GRATIS="$(awk -F'\t' '$3 == "1"' "$TMP/equipos-xcode.txt" | head -1)"
  if [ -n "$GRATIS" ]; then
    EQUIPO="$(campo "$GRATIS" 1)"
    NOMBRE_EQUIPO="$(sin_guion "$(campo "$GRATIS" 2)")"
    if [ "$N_XCODE" -gt 1 ]; then
      echo "En Xcode hay $N_XCODE equipos: uso el personal (gratuito), «${NOMBRE_EQUIPO}» ($EQUIPO)."
      awk -F'\t' -v e="$EQUIPO" '$1 != e { print "   (El otro: «" $2 "», " $1 ". Si quieres usarlo, díselo a Claude.)" }' "$TMP/equipos-xcode.txt"
    else
      echo "Cuenta de Apple en Xcode: el equipo personal (gratuito) «${NOMBRE_EQUIPO}» ($EQUIPO)."
    fi
  elif [ "$N_XCODE" -gt 0 ]; then
    LINEA="$(head -1 "$TMP/equipos-xcode.txt")"
    EQUIPO="$(campo "$LINEA" 1)"
    NOMBRE_EQUIPO="$(sin_guion "$(campo "$LINEA" 2)")"
    echo "En Xcode no veo ningún equipo personal (gratuito): uso «${NOMBRE_EQUIPO}» ($EQUIPO)$([ "$N_XCODE" -gt 1 ] && echo ", el primero de $N_XCODE")."
  elif [ -s "$TMP/equipos-certificados.txt" ]; then
    N_CERT="$(cut -f1 "$TMP/equipos-certificados.txt" | sort -u | grep -c .)"
    LINEA="$(head -1 "$TMP/equipos-certificados.txt")"
    EQUIPO="$(campo "$LINEA" 1)"
    echo "Equipo de desarrollo, del certificado «$(campo "$LINEA" 2)» del llavero: $EQUIPO."
    [ "$N_CERT" -gt 1 ] && echo "   (Hay $N_CERT equipos en el llavero: uso el primero; si no es el tuyo, díselo a Claude.)"
  elif [ -s "$TMP/equipos-perfiles.txt" ]; then
    LINEA="$(head -1 "$TMP/equipos-perfiles.txt")"
    EQUIPO="$(campo "$LINEA" 1)"
    NOMBRE_EQUIPO="$(sin_guion "$(campo "$LINEA" 2)")"
    echo "Equipo de desarrollo, de un perfil de Xcode de este Mac: $EQUIPO${NOMBRE_EQUIPO:+ («${NOMBRE_EQUIPO}»)}."
  fi
fi
if [ -z "$EQUIPO" ]; then
  echo "No encuentro tu equipo. Lo que he mirado (para Claude; sin valores):"
  echo "   Identidades de firma en el llavero: $(grep -c ') [0-9A-Fa-f]\{40\} ' "$TMP/identidades.txt" 2>/dev/null), y «Apple Development»: $(grep -c . "$TMP/nombres.txt")."
  echo "   Perfiles de Xcode en el disco: ${N_PERFILES}."
  if [ -s "$TMP/xcode.plist" ]; then
    python3 "$AYUDA" claves "$TMP/xcode.plist" 2>/dev/null | sed 's/^/   /'
  else
    echo "   Las preferencias de Xcode (defaults export com.apple.dt.Xcode): no se pueden leer."
  fi
  fallo "No encuentro tu equipo de desarrollo: ni en Xcode, ni en un certificado del llavero, ni en un perfil. Si tu cuenta
   ya está en Xcode › Settings › Apple Accounts (en un Xcode anterior al 26, Accounts), haz que Xcode cree tu certificado:
   pulsa tu cuenta › Manage Certificates… › el «+» de abajo › Apple Development › Done. Después, vuelve a lanzar esta
   tarea: el equipo lo saco de ese certificado. Si tu cuenta no está ahí: pulsa «+» o «Sign In…», elige «Apple Account» y
   entra con ella (la gratuita vale). (La contraseña se escribe solo en Xcode: esta tarea nunca la pide.)"
fi
ID_APP="$ID_BASE.$(printf '%s' "$EQUIPO" | tr '[:upper:]' '[:lower:]')"
echo "La app, en el iPad: $ID_APP (el identificador del simulador con tu equipo detrás, para que sea solo tuyo)."

# 4b) Lo que la app apuntó en el iPad la otra vez (su registro y el de sus fallos), al Mac. Lo que va dentro de los datos de
#     la app se lee y se escribe con «--user mobile» (foro de Apple); si devicectl no lo entiende, con «--username mobile» o
#     sin decirlo [Probable]. La forma que vale se apunta para cada orden (listar, copiar al iPad, copiar del iPad), no para
#     todas: en la primera prueba (24/12/2026, Xcode 27.3), listar quiso «--username» y copiar al iPad no lo entendía.
en_contenedor() {   # en_contenedor SALIDA SEGUNDOS ARGUMENTOS…: xcrun devicectl ARGUMENTOS… en los datos de la app
  local salida="$1" limite="$2" forma r clave sabida
  shift 2
  clave="FORMA_$(printf '%s_%s_%s' "$1" "$2" "$3" | tr -c 'A-Za-z0-9_' '_')"   # FORMA_device_copy_to…
  sabida="${!clave}"                            # sin «set -u»: vacía si aún no se sabe
  local formas=("--user mobile" "--username mobile" "ninguna")
  [ -n "$sabida" ] && formas=("$sabida" "${formas[@]}")
  for forma in "${formas[@]}"; do
    local extra=()
    [ "$forma" != "ninguna" ] && extra=($forma)
    con_limite "$limite" xcrun devicectl "$@" --domain-type appDataContainer --domain-identifier "$ID_APP" "${extra[@]}" \
      > "$salida" 2>&1
    r=$?
    if [ $r -eq 0 ]; then printf -v "$clave" '%s' "$forma"; return 0; fi
    dice "unknown option|unrecognized option|unexpected argument|unknown argument|invalid option|no such option" "$salida" || return $r
  done
  return 1
}
leer_del_ipad() {   # leer_del_ipad RUTA_EN_LA_APP FICHERO_DEL_MAC: lo copia del iPad (o falla, y el motivo queda en leer.txt)
  local d="$TMP/de-ipad.$RANDOM$RANDOM" f
  mkdir -p "$d"
  en_contenedor "$TMP/leer.txt" 300 device copy from --device "$DEV" --source "$1" --destination "$d/$(basename "$1")" \
    || return 1
  if [ -f "$d/$(basename "$1")" ]; then
    mv -f "$d/$(basename "$1")" "$2"
  else
    f="$(find "$d" -type f 2>/dev/null | head -1)"
    [ -n "$f" ] || return 1
    mv -f "$f" "$2"
  fi
}
traer_registros() {   # el registro de la app y el de sus fallos, del iPad a ~/.tcee (si están)
  local hay=""
  mkdir -p "$HOME/.tcee"
  leer_del_ipad "Library/Logs/ipad.log" "$TMP/ipad.log" && cp -f "$TMP/ipad.log" "$REGISTRO_APP" && hay=1
  leer_del_ipad "Library/Logs/ipad-fallos.log" "$TMP/ipad-fallos.log" && cp -f "$TMP/ipad-fallos.log" "$FALLOS_APP"
  [ -n "$hay" ]
}
ABRE_ANTES=0
if traer_registros; then
  ABRE_ANTES="$(grep -c 'app abre:' "$REGISTRO_APP" 2>/dev/null)"
  echo "El registro de la app de la otra vez, traído del iPad a ~/.tcee/ipad-dispositivo.log."
fi

# 5) La firma: Xcode hace el certificado (si aún no hay) y el perfil de este iPad para ID_APP, fabricando el proyecto mínimo de
#    app/ipad/firma con la firma automática. Primero con el iPad como destino (así lo apunta en la cuenta,
#    -allowProvisioningDeviceRegistration); si Xcode no lo ve como destino, para iOS en general (y el perfil tiene que llevar
#    el iPad igual). Si Xcode no puede (sin internet, sin cuenta…) y el perfil de la otra vez aún vale, ese, con un aviso.
PLANTILLA="$FUENTE/firma"
for f in project.pbxproj TCEEFirma.xcscheme Firma.swift; do
  [ -f "$PLANTILLA/$f" ] || fallo "Falta app/ipad/firma/$f (la plantilla del proyecto de la firma). Díselo a Claude."
done
PROY="$TMP/firma"
mkdir -p "$PROY/TCEEFirma.xcodeproj/xcshareddata/xcschemes"
cp "$PLANTILLA/project.pbxproj" "$PROY/TCEEFirma.xcodeproj/project.pbxproj"
cp "$PLANTILLA/TCEEFirma.xcscheme" "$PROY/TCEEFirma.xcodeproj/xcshareddata/xcschemes/TCEEFirma.xcscheme"
cp "$PLANTILLA/Firma.swift" "$PROY/Firma.swift"
RC_XB=0
provisionar() {   # provisionar DESTINO CARPETA: el proyecto de la firma, fabricado en CARPETA
  con_limite 1200 "$XCODEBUILD" -project "$PROY/TCEEFirma.xcodeproj" -scheme TCEEFirma -configuration Debug \
    -destination "$1" -derivedDataPath "$2" -allowProvisioningUpdates -allowProvisioningDeviceRegistration \
    DEVELOPMENT_TEAM="$EQUIPO" CODE_SIGN_STYLE=Automatic PRODUCT_BUNDLE_IDENTIFIER="$ID_APP" \
    IPHONEOS_DEPLOYMENT_TARGET="$MINIMO" build > "$TMP/xcodebuild.txt" 2>&1
  RC_XB=$?
  return $RC_XB
}
resumen_xcodebuild() {   # lo que importa de lo que dijo xcodebuild
  local f="$TMP/xcodebuild.txt"
  if grep -qiE "error|failed" "$f" 2>/dev/null; then
    grep -iE "error|failed|requires|no account|no profiles|provisioning|signing" "$f" | tail -15 | sed 's/^/   /'
  else
    tail -15 "$f" | sed 's/^/   /'
  fi
}
# cuando Xcode no ve el iPad como destino, o aún lo está preparando [Probable: los textos, de Xcode 15–16]
NO_DESTINO="Unable to find a destination|Unable to find a device|destination specifier|is not available because|is busy|for development\. Xcode will|Waiting for .* to (be ready|become available)"
echo ""
echo "Pidiendo a Xcode el perfil de este iPad, con tu cuenta (la primera vez hace también tu certificado; necesita internet)…"
LISTO_XB=""
if [ -n "$UDID" ]; then
  provisionar "id=$UDID" "$PROY/derivados-1" && LISTO_XB="$PROY/derivados-1"
  if [ -z "$LISTO_XB" ] && dice "$NO_DESTINO" "$TMP/xcodebuild.txt"; then
    resumen_xcodebuild
    echo "Xcode no ve el iPad como destino; lo intento para iOS en general (el perfil tiene que incluirlo igual)…"
    provisionar "generic/platform=iOS" "$PROY/derivados-2" && LISTO_XB="$PROY/derivados-2"
  fi
else
  provisionar "generic/platform=iOS" "$PROY/derivados-2" && LISTO_XB="$PROY/derivados-2"
fi
PERFIL_NUEVO=""
if [ -n "$LISTO_XB" ]; then
  APP_FIRMA="$LISTO_XB/Build/Products/Debug-iphoneos/TCEEFirma.app"
  [ -d "$APP_FIRMA" ] || APP_FIRMA="$(find "$LISTO_XB" -type d -name 'TCEEFirma.app' -prune 2>/dev/null | head -1)"
  if [ -n "$APP_FIRMA" ] && [ -f "$APP_FIRMA/embedded.mobileprovision" ]; then
    PERFIL_NUEVO="$APP_FIRMA/embedded.mobileprovision"
  else
    echo "Aviso: Xcode fabricó la app de la firma, pero sin perfil dentro (embedded.mobileprovision)."
  fi
fi
leer_perfil() {   # leer_perfil FICHERO: lo descifra en $TMP/perfil.plist y deja sus datos en $TMP/perfil.txt
  security cms -D -i "$1" > "$TMP/perfil.plist" 2> "$TMP/cms.txt" < /dev/null || return 1
  python3 "$AYUDA" perfil "$TMP/perfil.plist" "$UDID" > "$TMP/perfil.txt"
}
dato_perfil() { sed -n "s/^$1=//p" "$TMP/perfil.txt" | head -1; }
explicar_xcodebuild() {   # MOTIVO_XB: qué le pasó a xcodebuild, en llano
  local f="$TMP/xcodebuild.txt"
  if dice "license" "$f"; then
    MOTIVO_XB="Falta aceptar la licencia de Xcode: abre Xcode una vez, pulsa «Agree» (Aceptar) y vuelve a lanzar esta tarea."
  elif dice "No Accounts|No account for team|Add a new account|session has expired|sign in again|log in again|Unable to log in|requires a development team|account.*(credentials|expired|not valid|invalid)" "$f"; then
    MOTIVO_XB="$TEXTO_CUENTA"
  elif dice "App ID limit|maximum App ID|maximum number of App IDs" "$f"; then
    MOTIVO_XB="Con la cuenta gratuita, Apple deja hacer como mucho 10 identificadores de app cada 7 días, y ya están hechos.
   Espera unos días y vuelve a lanzar esta tarea (la app que ya tienes en el iPad sigue igual mientras su perfil valga)."
  elif dice "is not available\. Please enter a different string|cannot be registered to your development team" "$f"; then
    MOTIVO_XB="Apple no deja usar el identificador de la app ($ID_APP) con tu cuenta. Díselo a Claude."
  elif dice "has no devices|no devices from which|Connect a device|not registered|doesn.t include the currently selected device|does not include the currently selected device" "$f"; then
    MOTIVO_XB="Xcode no ha podido apuntar este iPad en tu cuenta. Conéctalo con el cable, desbloquéalo, abre Xcode, ve a
   ${DEVICE_HUB}, elige el iPad y espera a que salga sin avisos. Después, vuelve a lanzar esta tarea."
  elif dice "Developer Mode" "$f"; then
    MOTIVO_XB="El iPad tiene apagado el Modo de desarrollador: en el iPad, Ajustes › Privacidad y seguridad, al final, Modo
   de desarrollador; actívalo y reinicia. Después, vuelve a lanzar esta tarea."
  elif dice "is busy|for development\. Xcode will|Waiting for .* to (be ready|become available)" "$f"; then
    MOTIVO_XB="Xcode aún está preparando el iPad. Déjalo conectado y desbloqueado, abre Xcode, ve a ${DEVICE_HUB},
   elige el iPad y espera a que acabe. Después, vuelve a lanzar esta tarea."
  elif dice "errSecInternalComponent|User interaction is not allowed|keychain is locked" "$f"; then
    MOTIVO_XB="macOS no ha dejado a Xcode usar tu certificado del llavero. Desbloquea el Mac, abre Xcode una vez y vuelve a
   lanzar esta tarea; si el Mac pregunta por el llavero, pulsa «Permitir siempre»."
  elif dice "(device|iPad) is locked|passcode" "$f"; then
    MOTIVO_XB="El iPad está bloqueado: desbloquéalo y vuelve a lanzar esta tarea."
  elif dice "Communication with Apple failed|network|offline|internet|timed out|NSURLErrorDomain" "$f"; then
    MOTIVO_XB="Xcode no ha podido hablar con Apple para hacer el perfil (¿el Mac sin internet?). Comprueba la conexión y vuelve
   a lanzar esta tarea."
  elif [ "$RC_XB" = 124 ]; then
    MOTIVO_XB="Xcode tardaba demasiado en hacer el perfil y lo he parado. Vuelve a lanzar esta tarea; si vuelve a pasar,
   díselo a Claude."
  else
    MOTIVO_XB="Xcode no ha podido hacer el perfil de la app (lo que dijo, justo encima). Díselo a Claude."
  fi
}
PERFIL=""
if [ -n "$PERFIL_NUEVO" ] && leer_perfil "$PERFIL_NUEVO"; then
  PERFIL="$PERFIL_NUEVO"
  mkdir -p "$PERFILES"
  cp -f "$PERFIL" "$PERFILES/$ID_APP.mobileprovision"
else
  [ -n "$LISTO_XB" ] || resumen_xcodebuild
  explicar_xcodebuild
  [ -n "$PERFIL_NUEVO" ] && MOTIVO_XB="No he podido leer el perfil que hizo Xcode ($(head -1 "$TMP/cms.txt" 2>/dev/null)). Díselo a Claude."
  GUARDADO="$PERFILES/$ID_APP.mobileprovision"
  if [ -f "$GUARDADO" ] && leer_perfil "$GUARDADO" && [ "$(dato_perfil caduca_ts)" -gt "$(( $(date +%s) + 3600 ))" ] 2>/dev/null \
     && [ "$(dato_perfil con_ipad)" != "0" ]; then
    echo ""
    echo "Aviso: $MOTIVO_XB"
    echo "   Mientras, uso el perfil de la otra vez, que vale hasta el $(dato_perfil caduca)."
    PERFIL="$GUARDADO"
  else
    fallo "$MOTIVO_XB
   (No he tocado el iPad.)"
  fi
fi
APLICACION="$(dato_perfil aplicacion)"
case "$APLICACION" in
  *".$ID_APP") ;;
  *) fallo "El perfil que hizo Xcode es para «${APLICACION}», no para $ID_APP. Díselo a Claude. No he tocado el iPad." ;;
esac
[ "$(dato_perfil equipo)" = "$EQUIPO" ] || echo "Aviso: el perfil es del equipo $(dato_perfil equipo), no del $EQUIPO."
if [ "$(dato_perfil con_ipad)" = "0" ]; then
  fallo "El perfil que hizo Xcode no incluye este iPad, así que no lo aceptaría. Conéctalo con el cable, desbloquéalo, abre
   Xcode, ve a ${DEVICE_HUB}, elige el iPad y espera a que salga sin avisos (así Xcode lo apunta en tu
   cuenta). Después, vuelve a lanzar esta tarea. No he tocado el iPad."
fi
DERECHOS="$TMP/derechos.plist"
"$PLISTBUDDY" -x -c "Print :Entitlements" "$TMP/perfil.plist" > "$DERECHOS" 2> "$TMP/pb.txt" && plutil -lint "$DERECHOS" >/dev/null 2>&1 \
  || { cat "$TMP/pb.txt"; fallo "No he podido sacar del perfil sus derechos (Entitlements). Díselo a Claude. No he tocado el iPad."; }
security find-identity -v -p codesigning > "$TMP/identidades.txt" 2>/dev/null < /dev/null   # Xcode pudo hacer uno nuevo
ELEGIDA="$(python3 "$AYUDA" identidad "$TMP/identidades.txt" "$(dato_perfil certificados)")"
if [ -z "$ELEGIDA" ]; then
  fallo "En el llavero de este Mac no está el certificado con el que Xcode hizo el perfil. En Xcode › Settings › Apple Accounts,
   elige tu cuenta y pulsa «Manage Certificates…»; si no hay ninguno «Apple Development», pulsa «+» y elige «Apple
   Development». Después, vuelve a lanzar esta tarea. No he tocado el iPad."
fi
IDENTIDAD="$(campo "$ELEGIDA" 1)"
NOMBRE_IDENTIDAD="$(sin_guion "$(campo "$ELEGIDA" 2)")"
DIAS="$(sin_guion "$(dato_perfil dias)")"
echo "Perfil: «$(dato_perfil nombre)», válido hasta el $(dato_perfil caduca)${DIAS:+ (dura $DIAS días)}."
echo "Firma: «${NOMBRE_IDENTIDAD}»."

# 6) MuPDF para guardar las marcas (main/VISOR.md §10b): scripts/instalar_mupdf_ios.sh, para el iPad (fabrica la primera vez,
#    desde las fuentes que ya bajó el simulador, y prueba en este Mac). Nunca para la tarea: si dice que no, sin guardar.
MUPDF_LISTO=""
MUPDF_TEXTO=""
MUPDF_MOTIVO=""
ENLACE_MUPDF=()
if [ -f "$FUENTE/mupdf.conf" ]; then
  # shellcheck source=../app/ipad/mupdf.conf
  MUPDF_VERSION_IPAD="$(. "$FUENTE/mupdf.conf"; printf '%s' "$MUPDF_VERSION")"
  bash "$MAIN/scripts/instalar_mupdf_ios.sh" "$MINIMO" dispositivo < /dev/null 2>&1 | tee "$TMP/mupdf.txt"
  DISP_MUPDF="${TCEE_MUPDF_IOS_DIR:-$HOME/.tcee/mupdf-ios}/$MUPDF_VERSION_IPAD/dispositivo"
  if tail -1 "$TMP/mupdf.txt" | grep -q '^MuPDF del iPad: sí' && [ -f "$DISP_MUPDF/guardar.o" ] \
     && [ -f "$DISP_MUPDF/libmupdf.a" ] && [ -f "$DISP_MUPDF/libmupdf-third.a" ]; then
    MUPDF_LISTO=1
    MUPDF_TEXTO="$MUPDF_VERSION_IPAD"
    ENLACE_MUPDF=(-I "$MAIN/app/mac/MuPDF" -Xlinker "$DISP_MUPDF/guardar.o" -Xlinker "$DISP_MUPDF/libmupdf.a"
                  -Xlinker "$DISP_MUPDF/libmupdf-third.a" -lc++)
  else
    MUPDF_MOTIVO="$(tail -1 "$TMP/mupdf.txt" | sed -n 's/^MuPDF del iPad: no (\(.*\))\..*/\1/p')"
    [ -n "$MUPDF_MOTIVO" ] || MUPDF_MOTIVO="no se pudo preparar (más arriba, en el registro)"
  fi
else
  MUPDF_MOTIVO="falta app/ipad/mupdf.conf"
fi

# 7) Fabricarla, como el simulador (la misma lista y las mismas opciones que compilar() de instalar_ipad.sh), para el iPad.
#    Si con MuPDF no compila, sin él. Sin PDFium no se prueba: no serviría.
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
OBJETIVO="arm64-apple-ios$MINIMO"
compilar() {
  local enlace=()
  [ -n "$PDFIUM_LISTO" ] && enlace=("${ENLACE[@]}" -Xlinker -rpath -Xlinker @executable_path/Frameworks)
  [ -n "$MUPDF_LISTO" ] && enlace+=("${ENLACE_MUPDF[@]}")
  SDKROOT="$SDK" "$SWIFTC" -O -parse-as-library -swift-version 5 -module-name TCEE -target "$OBJETIVO" -sdk "$SDK" \
    "${FUENTES[@]}" "${enlace[@]}" -o "$APP/TCEE" > "$TMP/errores.txt" 2>&1 < /dev/null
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
[ -n "$LISTO" ] || fallo "No se pudo fabricar la app del iPad (el error está justo encima). No he tocado el iPad.
   Díselo a Claude: el registro está en main/app/.ipad-dispositivo.log."

# 8) El paquete: Info.plist (la plantilla del simulador, para iPhoneOS, con el identificador del iPad puesto con PlistBuddy, en
#    binario), PkgInfo, PDFium y sus licencias, la licencia de MuPDF y el perfil (embedded.mobileprovision). La firma, con la
#    identidad del perfil: primero PDFium, luego la app, con los derechos del perfil.
VERSION="$(tr -d '[:space:]' < "$MAIN/app/mac/VERSION" 2>/dev/null)"; [ -n "$VERSION" ] || VERSION="0.0"
sed -e "s|__VERSION__|$(para_plist "$VERSION")|g" -e "s|__MINIMO__|$MINIMO|g" -e "s|__PLATAFORMA__|iPhoneOS|g" \
  -e "s|__PLATAFORMA_DT__|iphoneos|g" -e "s|__SDK_NOMBRE__|iphoneos$(para_plist "$SDK_VERSION")|g" \
  -e "s|__SDK_VERSION__|$(para_plist "$SDK_VERSION")|g" -e "s|__PDFIUM__|$(para_plist "$PDFIUM_TEXTO")|g" \
  "$FUENTE/Info.plist" > "$APP/Info.plist" || fallo "No se pudo preparar Info.plist."
if grep -q '__[A-Z][A-Z_]*__' "$APP/Info.plist"; then
  fallo "app/ipad/Info.plist lleva marcas que este guion no sabe rellenar ($(grep -o '__[A-Z][A-Z_]*__' "$APP/Info.plist" | sort -u | tr '\n' ' ')).
   Díselo a Claude. No he tocado el iPad."
fi
plutil -lint "$APP/Info.plist" >/dev/null || fallo "Info.plist no es válido."
"$PLISTBUDDY" -c "Set :CFBundleIdentifier $ID_APP" "$APP/Info.plist" >/dev/null 2>&1 \
  || fallo "No se pudo poner el identificador del iPad ($ID_APP) en Info.plist."
plutil -convert binary1 "$APP/Info.plist" || fallo "No se pudo pasar Info.plist a binario."
printf 'APPL????' > "$APP/PkgInfo"
mkdir -p "$APP/Frameworks" "$APP/PDFium"
if [ "$TIPO_PDFIUM" = "framework" ]; then
  cp -R "$TMP/Frameworks/pdfium.framework" "$APP/Frameworks/" || fallo "No se pudo meter PDFium en la app."
  FIRMAR_PDFIUM="$APP/Frameworks/pdfium.framework"
else
  cp "$TMP/Frameworks/libpdfium.dylib" "$APP/Frameworks/" || fallo "No se pudo meter PDFium en la app."
  FIRMAR_PDFIUM="$APP/Frameworks/libpdfium.dylib"
fi
cp -R "$DIR/LICENSE" "$DIR/VERSION" "$DIR/licenses" "$APP/PDFium/" 2>/dev/null
if [ -n "$MUPDF_LISTO" ]; then
  mkdir -p "$APP/MuPDF"
  cp "$DISP_MUPDF/COPYING" "$APP/MuPDF/COPYING" 2>/dev/null
  echo "MuPDF $MUPDF_TEXTO, dentro de la app (para guardar las marcas en el PDF)."
else
  echo ""
  echo "Aviso: la app se fabrica sin MuPDF ($MUPDF_MOTIVO). Las marcas se harán y se verán, pero no se guardarán en el PDF:"
  echo "díselo a Claude (el registro está en main/app/.ipad-dispositivo.log)."
fi
cp "$PERFIL" "$APP/embedded.mobileprovision" || fallo "No se pudo meter el perfil en la app."
firmar() {   # firmar [--entitlements F] RUTA: con la identidad del perfil (por su huella), con los derechos en DER también
  codesign --force --sign "$IDENTIDAD" --timestamp=none --generate-entitlement-der "$@" > "$TMP/firma.txt" 2>&1 < /dev/null \
    && return 0
  if dice "generate-entitlement-der" "$TMP/firma.txt"; then   # un codesign que no lo entiende: ya lo hace solo
    codesign --force --sign "$IDENTIDAD" --timestamp=none "$@" > "$TMP/firma.txt" 2>&1 < /dev/null && return 0
  fi
  cat "$TMP/firma.txt"
  return 1
}
echo ""
echo "Firmando la app con tu certificado («${NOMBRE_IDENTIDAD}»)…"
echo "   (Si el Mac pregunta si «codesign» puede usar una clave del llavero, es para esta firma: esa ventana es del propio Mac;"
echo "   escribe allí la contraseña con la que entras en el Mac y pulsa «Permitir siempre».)"
firmar "$FIRMAR_PDFIUM" || fallo "No se pudo firmar PDFium con tu certificado (el motivo, justo encima). No he tocado el iPad."
firmar --entitlements "$DERECHOS" "$APP" || fallo "No se pudo firmar la app con tu certificado (el motivo, justo encima). No he
   tocado el iPad."
if ! codesign --verify --strict --deep "$APP" > "$TMP/verificar.txt" 2>&1 < /dev/null; then
  sed 's/^/   /' "$TMP/verificar.txt"
  echo "Aviso: codesign no da por buena la firma de la app (justo encima). La instalo igual: el iPad dirá."
fi
echo "App fabricada y firmada: TCEE $VERSION para iPad (iPadOS $MINIMO o posterior), $ID_APP."

# 9) Instalarla (devicectl device install app). Si el iPad dice que no, por qué, en llano.
echo ""
echo "Instalando en el iPad ($POR; unos segundos, algo más por wifi)…"
con_limite 900 xcrun devicectl device install app --device "$DEV" "$APP" > "$TMP/instalar.txt" 2>&1
R=$?
if [ $R -ne 0 ]; then
  sed 's/^/   /' "$TMP/instalar.txt" | tail -25
  F="$TMP/instalar.txt"
  if dice "maximum number of apps|app limit|limit of (3|three)|free (provisioning|development) profiles" "$F"; then
    fallo "El iPad no deja instalar más apps tuyas: con la cuenta gratuita caben como mucho 3 a la vez. Borra en el iPad alguna
   que ya no uses (mantén pulsado su icono › Eliminar app) y vuelve a lanzar esta tarea."
  elif dice "Developer Mode" "$F"; then
    modo_apagado
  elif dice "locked|passcode" "$F"; then
    bloqueado "El iPad está bloqueado y no ha dejado instalar la app."
  elif dice "not paired|pairing" "$F"; then
    confiar_en_mac
  elif dice "Developer Disk Image|disk image|busy|Preparing" "$F"; then
    preparando
  elif dice "valid provisioning profile|0xe8008015|0xe8008012|ApplicationVerificationFailed|profile" "$F"; then
    fallo "El iPad no acepta el perfil de la app (lo que dijo, justo encima). Vuelve a lanzar esta tarea; si vuelve a pasar,
   díselo a Claude."
  elif dice "signature|signed|0xe8008018|0xe800801c" "$F"; then
    fallo "El iPad no acepta la firma de la app (lo que dijo, justo encima). Díselo a Claude."
  elif [ $R -eq 124 ]; then
    fallo "Instalar en el iPad tardaba demasiado y lo he parado. Comprueba que está conectado y desbloqueado, y vuelve a lanzar
   esta tarea."
  fi
  fallo "El iPad no ha aceptado la app (lo que dijo, justo encima). Díselo a Claude."
fi
echo "Instalada en el iPad."

# 10) Unos PDF de prueba en sus Documentos: los mismos que el simulador (los compilados de los temas, como mucho cuatro: el más
#     pequeño, el más grande y dos de en medio), sin pisar los que la app ha cambiado. Lo que hay en el iPad se sabe por
#     devicectl device info files (de Documents o, si no, del contenedor entero, si se ve que mira dentro de las carpetas); lo
#     que tiene cada PDF, copiándolo al Mac. La suma de cada copia que se pone se apunta aquí, en el Mac
#     (~/.tcee/ipad/dispositivo-copias.tsv): la que ya no la tiene, la cambió la app (marcas guardadas) y no se toca. Uno que
#     no se puede leer, o con el mismo nombre pero no puesto por esta tarea, tampoco. Si no se sabe qué hay, no se copia nada.
#     Son del usuario: van a su iPad, nunca a git.
LISTADO=""
: > "$TMP/en-ipad.txt"
for SUB in "documentos" "todo"; do
  rm -f "$TMP/ficheros.json"
  if [ "$SUB" = "documentos" ]; then
    en_contenedor "$TMP/ficheros.txt" 120 device info files --device "$DEV" --subdirectory Documents --json-output "$TMP/ficheros.json"
  else
    en_contenedor "$TMP/ficheros.txt" 120 device info files --device "$DEV" --json-output "$TMP/ficheros.json"
  fi
  [ $? -eq 0 ] || continue
  if python3 "$AYUDA" ficheros "$TMP/ficheros.json" "$SUB" > "$TMP/en-ipad.txt" 2>/dev/null; then LISTADO="$SUB"; break; fi
done
[ -n "$LISTADO" ] || sed 's/^/   /' "$TMP/ficheros.txt" 2>/dev/null | tail -5
NO_EXISTE="No such file|does not exist|doesn.t exist|couldn.t be found|could not be found|not be found|NSCocoaErrorDomain.*(260|Code=4)|NSPOSIXErrorDomain.*(Code=2|error 2)|ENOENT"
mkdir -p "$CARPETA_IPAD"
touch "$COPIAS"
CLAVE="${UDID:-$DEV}"
apuntada() { awk -F'\t' -v u="$CLAVE" -v a="$ID_APP" -v n="$1" '$1 == u && $2 == a && $3 == n { s = $4 } END { print s }' "$COPIAS"; }
apuntar() {   # apuntar NOMBRE SUMA: la suma de la copia que se acaba de poner (o de la que ya estaba igual)
  awk -F'\t' -v u="$CLAVE" -v a="$ID_APP" -v n="$1" '!($1 == u && $2 == a && $3 == n)' "$COPIAS" > "$COPIAS.nuevo" \
    && printf '%s\t%s\t%s\t%s\n' "$CLAVE" "$ID_APP" "$1" "$2" >> "$COPIAS.nuevo" && mv -f "$COPIAS.nuevo" "$COPIAS"
}
LISTA="$TMP/temas.txt"
: > "$LISTA"
for f in "$TCEE"/temario/Ejercicio-*/Parte-*/*/*.pdf; do
  [ -f "$f" ] || continue
  [ "$(basename "$f" .pdf)" = "$(basename "$(dirname "$f")")" ] || continue
  printf '%s\t%s\n' "$(bytes "$f")" "$f" >> "$LISTA"
done
sort -n "$LISTA" > "$LISTA.orden"
N=$(grep -c . "$LISTA.orden")
echo ""
if [ "$N" -eq 0 ]; then
  echo "Aviso: no he encontrado PDF compilados de temas: la lista de la app saldrá vacía (se pueden añadir con el Finder,"
  echo "en el iPad › Archivos › TCEE, o en el iPad con la app Archivos, En mi iPad › TCEE)."
else
  if [ "$N" -le 4 ]; then INDICES="$(seq 1 "$N")"; else INDICES="1 $(( (N + 2) / 3 )) $(( (2 * N + 2) / 3 )) $N"; fi
  COPIADOS=0; YA=0; CON_MARCAS=0; AJENOS=0; SIN_LEER=0; MAL=0; TOTAL=0
  for i in $INDICES; do
    f="$(sed -n "${i}p" "$LISTA.orden" | cut -f2-)"
    [ -n "$f" ] || continue
    NOMBRE_PDF="$(basename "$f")"
    S_FUENTE="$(suma "$f")"
    S_APUNTADA="$(apuntada "$NOMBRE_PDF")"
    TOTAL=$((TOTAL + $(bytes "$f")))
    ESTA="?"
    if [ -n "$LISTADO" ]; then
      if grep -qxF "$NOMBRE_PDF" "$TMP/en-ipad.txt"; then ESTA="si"; else ESTA="no"; fi
    fi
    S_IPAD=""
    if [ "$ESTA" != "no" ]; then
      if leer_del_ipad "Documents/$NOMBRE_PDF" "$TMP/leido.pdf"; then
        ESTA="si"
        S_IPAD="$(suma "$TMP/leido.pdf")"
      elif [ "$ESTA" = "?" ] && dice "$NO_EXISTE" "$TMP/leer.txt"; then
        ESTA="no"
      fi
    fi
    PONER=""
    if [ "$ESTA" = "no" ]; then
      PONER=1
    elif [ "$ESTA" = "si" ] && [ -n "$S_IPAD" ]; then
      if [ "$S_IPAD" = "$S_FUENTE" ]; then
        YA=$((YA + 1))
        [ "$S_APUNTADA" = "$S_IPAD" ] || apuntar "$NOMBRE_PDF" "$S_IPAD"
      elif [ -z "$S_APUNTADA" ]; then
        AJENOS=$((AJENOS + 1))            # con el mismo nombre, pero no lo puso esta tarea: no se toca
        echo "   $NOMBRE_PDF: en el iPad hay uno con ese nombre que no puse yo; no lo toco."
      elif [ "$S_IPAD" != "$S_APUNTADA" ]; then
        CON_MARCAS=$((CON_MARCAS + 1))    # cambiado en la app (marcas guardadas): no se pisa
      else
        PONER=1                           # el de la otra vez, sin cambiar, y el tema compilado otra vez: se pone al día
      fi
    else
      SIN_LEER=$((SIN_LEER + 1))          # no se sabe qué tiene (o si está): no se toca
    fi
    if [ -n "$PONER" ]; then
      if en_contenedor "$TMP/copiar.txt" 600 device copy to --device "$DEV" --source "$f" --destination "Documents/$NOMBRE_PDF"; then
        COPIADOS=$((COPIADOS + 1))
        apuntar "$NOMBRE_PDF" "$S_FUENTE"
      else
        MAL=$((MAL + 1))
        echo "   $NOMBRE_PDF: no se pudo copiar al iPad:"
        sed 's/^/      /' "$TMP/copiar.txt" | tail -4
      fi
    fi
  done
  echo "PDF de prueba en los Documentos de la app: $((COPIADOS + YA + CON_MARCAS)) de temas ($COPIADOS copiados ahora, $YA que ya"
  echo "estaban iguales y $CON_MARCAS con marcas guardadas en la app, que no se tocan; $((TOTAL / 1048576)) MB en total)."
  [ "$AJENOS" -gt 0 ] && echo "   $AJENOS con el mismo nombre que uno de los míos, pero puesto por otro camino: no los toco."
  if [ "$SIN_LEER" -gt 0 ]; then
    echo "   $SIN_LEER que no he podido leer en el iPad, así que no los he tocado (podrían tener marcas). Si faltan en la app,"
    echo "   pásalos tú con el Finder: elige el iPad en la barra de la izquierda › Archivos › arrástralos a TCEE."
  fi
  [ "$MAL" -gt 0 ] && echo "   $MAL no se pudieron copiar (justo encima)."
fi

# 11) Abrirla (cerrando la de antes) con MallocSpaceEfficient=1, como en el simulador, si devicectl deja pasar variables
#     (--environment-variables [Probable]); si no, sin ella. Con el iPad bloqueado, instalar vale pero abrir no
#     (flaviocopes.com). La primera vez, el iPad aún no se fía de la cuenta: se dice dónde aceptarla. Después se mira si sigue
#     abierta y se trae su registro.
lanzar() {   # lanzar con|sin
  local extra=()
  [ "$1" = "con" ] && extra=(--environment-variables '{"MallocSpaceEfficient": "1"}')
  rm -f "$TMP/lanzar.json"
  con_limite 120 xcrun devicectl device process launch --terminate-existing --device "$DEV" "${extra[@]}" \
    --json-output "$TMP/lanzar.json" "$ID_APP" > "$TMP/lanzar.txt" 2>&1
}
echo ""
echo "Abriendo la app en el iPad…"
lanzar con
R=$?
if [ $R -ne 0 ] && dice "environment-variables|unknown option|unrecognized option|unexpected argument" "$TMP/lanzar.txt"; then
  echo "(devicectl no deja pasar variables a la app: la abro sin MallocSpaceEfficient=1.)"
  lanzar sin
  R=$?
fi
sed 's/^/   /' "$TMP/lanzar.txt" | tail -12
if [ $R -ne 0 ]; then
  cat "$TMP/lanzar.json" >> "$TMP/lanzar.txt" 2>/dev/null
  F="$TMP/lanzar.txt"
  CUENTA_IPAD="$(printf '%s' "$NOMBRE_IDENTIDAD" | sed -n 's/^[^:]*: *\(.*\) ([^)]*)$/\1/p')"
  if dice "explicitly trusted|has not been trusted|untrusted|not trusted|inadequate entitlements" "$F"; then
    fallo "La app ya está en el iPad, pero el iPad aún no se fía de tu cuenta de desarrollador (pasa la primera vez). En el
   iPad, con internet: Ajustes › General › VPN y gestión de dispositivos › en «App de desarrollador», toca
   «${NOMBRE_IDENTIDAD:-Apple Development: tu cuenta}» › «Confiar en ${CUENTA_IPAD:-tu cuenta}» › Confiar. Después, vuelve a
   lanzar esta tarea (o toca TCEE en el iPad). Si ya lo habías hecho, vuelve a lanzarla igual: puede que el perfil haya
   caducado."
  elif dice "unlocked|locked|passcode" "$F"; then
    bloqueado "La app ya está en el iPad, pero no se abre con el iPad bloqueado." "(o toca TCEE en el iPad)"
  elif dice "expired|no longer available|caducad" "$F"; then
    fallo "El perfil de la app ha caducado (con la cuenta gratuita duran 7 días). Vuelve a lanzar esta tarea: hace uno nuevo."
  elif dice "Developer Mode" "$F"; then
    modo_apagado
  elif [ $R -eq 124 ]; then
    fallo "Abrir la app tardaba demasiado y lo he parado. La app ya está en el iPad: tócala allí; si no abre, díselo a Claude."
  fi
  fallo "La app ya está en el iPad, pero no se ha abierto (lo que dijo, justo encima). Toca TCEE en el iPad; si no abre,
   díselo a Claude."
fi
PID="$(python3 "$AYUDA" pid "$TMP/lanzar.json" 2>/dev/null)"
sleep "$ESPERA"
VIVA="?"
if con_limite 60 xcrun devicectl device info processes --device "$DEV" --json-output "$TMP/procesos.json" > "$TMP/procesos.txt" 2>&1; then
  VIVA="$(python3 "$AYUDA" vivo "$TMP/procesos.json" "$PID" 2>/dev/null)"
  [ -n "$VIVA" ] || VIVA="?"
fi
TRAIDO=""
traer_registros && TRAIDO=1
ABRE_AHORA="$(grep -c 'app abre:' "$REGISTRO_APP" 2>/dev/null)"
DIJO=""
[ -n "$TRAIDO" ] && [ "${ABRE_AHORA:-0}" -gt "${ABRE_ANTES:-0}" ] 2>/dev/null && DIJO="$(grep 'app abre:' "$REGISTRO_APP" | tail -1)"
if [ "$VIVA" = "no" ]; then
  echo ""
  echo "La app se ha cerrado al abrirse."
  [ -n "$DIJO" ] && echo "   Lo último que apuntó: $DIJO"
  if [ -s "$FALLOS_APP" ]; then
    echo "   Lo que dijo al caerse (~/.tcee/ipad-dispositivo-fallos.log):"
    tail -20 "$FALLOS_APP" | sed 's/^/      /'
  fi
  fallo "La app del iPad se cierra al abrirse (lo que dijo, justo encima, si lo dijo). Díselo a Claude: puede ver también lo que
   apunta el iPad en Ajustes › Privacidad y seguridad › Análisis y mejoras › Datos de análisis (los «TCEE-…»)."
fi
[ "$VIVA" = "?" ] && echo "(No he podido comprobar si la app sigue abierta: mírala en el iPad.)"
if [ -n "$DIJO" ]; then
  echo "La app dice: ${DIJO#* app abre: }"
elif [ -n "$TRAIDO" ]; then
  echo "(La app aún no ha apuntado en su registro que se ha abierto.)"
else
  echo "(No he podido traer el registro de la app del iPad; no pasa nada para probarla.)"
fi

# 12) Lo que hay que probar
echo ""
echo "✅ La app TCEE $VERSION está instalada y abierta en el iPad «${NOMBRE_IPAD}»${MODELO:+ ($MODELO)}, iPadOS ${SISTEMA_IPAD:-?}, $POR."
echo "   Firmada con tu cuenta (equipo $EQUIPO): el perfil vale hasta el $(dato_perfil caduca). Desde entonces la app no se abre"
echo "   (con la cuenta gratuita, a los 7 días): vuelve a lanzar esta tarea y lo que tengas en la app se queda."
[ -n "$MUPDF_LISTO" ] || echo "   Sin MuPDF: las marcas se hacen y se ven, pero no se guardan en el PDF (díselo a Claude)."
echo "   Qué probar (main/APP.md §21, «0.61»), en el iPad:"
echo "   1. Abre un PDF de la lista: se lee y se desplaza con el dedo."
echo "   2. Elige el Lápiz en la paleta (el botón de debajo de la T) y escribe con el Apple Pencil sobre la página; con el"
echo "      dedo, la página se sigue desplazando."
echo "   3. En el menú del Lápiz, cambia el color y el grosor, y escribe otra vez."
echo "   4. Deshaz lo último que has escrito: se va."
echo "   5. Vuelve a la lista y abre otra vez el PDF: lo escrito sigue ahí (se ha guardado)."
echo "   6. Con el Pencil Pro, apriétalo: la paleta sale junto a la punta (si en Ajustes › Apple Pencil está «Mostrar la"
echo "      paleta de herramientas»)."
echo "   7. Acerca la punta a la pantalla sin tocarla: se ve su sombra."
echo "   Para pasar más PDF: en el Finder, elige el iPad en la barra de la izquierda › Archivos › arrástralos a TCEE (o en el"
echo "   iPad, con la app Archivos: En mi iPad › TCEE)."
if [ "$POR" = "por cable" ]; then
  if [ -n "$XCODE_MAYOR" ] && [ "$XCODE_MAYOR" -ge 27 ] 2>/dev/null; then
    echo "   Para instalar sin cable la próxima vez: no hace falta nada más. Con el iPad ya emparejado, basta con que esté"
    echo "   encendido, desbloqueado y en la misma wifi que el Mac."
  else
    echo "   Para instalar sin cable la próxima vez: con el iPad conectado, en Xcode › Window › Devices and Simulators, elige el"
    echo "   iPad y marca «Connect via network». Desde entonces basta con que esté encendido, desbloqueado y en la misma wifi."
  fi
fi
echo "   El registro de la app se queda en el iPad: esta tarea lo trae a ~/.tcee/ipad-dispositivo.log cada vez que la lanzas."
echo "   Cuando acabes de probar, vuelve a lanzarla (así llega también lo de esta prueba) y díselo a Claude."
