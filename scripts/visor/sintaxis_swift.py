#!/usr/bin/env python3
"""Comprueba la sintaxis de ficheros Swift sin compilador (en la nube no hay ni macOS ni swiftc): los analiza con tree-sitter
y lista los nodos ERROR o MISSING. No comprueba tipos: eso solo lo hace swiftc en el Mac, al instalar (VISOR.md §11).
Necesita: pip install tree-sitter tree-sitter-swift (con --break-system-packages si hace falta).

Con --modulos, todos los ficheros de app/mac y, además, los nombres repetidos entre ficheros que se compilan juntos (la app:
TCEE.swift y Visor; las pruebas: Visor y Pruebas): dos funciones con el mismo nombre, las mismas etiquetas y los mismos tipos
(el valor por defecto no cuenta), o dos tipos o variables con el mismo nombre, en ficheros distintos y no las dos private,
en lo más alto o dentro del mismo tipo. swiftc dice «invalid redeclaration» (VISOR.md §4, I2): así se paró la instalación
de la 0.48 el 20/12/2026, por un cerca() de PruebasMarcas.swift que ya estaba en PruebasCoordenadas.swift.

Desde la 0.57 (F6), con --nucleo, el núcleo del visor (NUCLEO; VISOR.md §3), que la app del iPad usa tal cual:
fuera de los bloques «#if canImport(AppKit)» y «#if os(macOS)» (hasta su #else o #endif) y sin contar comentarios ni textos,
ni import AppKit, Cocoa, UIKit, SwiftUI, WebKit, PDFKit o QuartzCore, ni tipos NS* que no sean de Foundation (los que también
tiene iOS: FOUNDATION_NS), ni homeDirectoryForCurrentUser, Process() o NSWorkspace, ni tipos que solo se declaren fuera del
núcleo (en TCEE.swift, en la vista del Mac o dentro de esos bloques). Y cada fichero de Visor/, en el núcleo o en VISTA_MAC.
Desde la 0.58, la lista del núcleo es app/ipad/nucleo.txt (la misma que compila scripts/instalar_ipad.sh).

Desde la 0.58, con --ipad, la app del iPad (app/ipad, VISOR.md §13), que se compila con el núcleo en un módulo: la sintaxis de
app/ipad/*.swift; que no use nada del Mac (ni AppKit, Cocoa, PDFKit, WebKit, ni NS* que no sean de Foundation o de UIKit, ni
lo que solo tiene macOS, ni los tipos que solo se declaran fuera del núcleo: la vista del Mac, TCEE.swift o los bloques del
Mac del núcleo); los nombres repetidos en el módulo (núcleo y app/ipad); que las reglas copiadas de MesaLectura en
PedidosTactil.swift y, desde la 0.59, en TextoTactil.swift (seleccionar, copiar y buscar) sigan iguales que las del Mac
(COPIAS_MAC: sus funciones y sus números); y que Info.plist sea un plist con lo que la app necesita (la escena, EscenaTCEE,
declarada con @objc).

Uso: python3 scripts/visor/sintaxis_swift.py FICHERO.swift [...]   (sale con 1 si algún fichero tiene errores)
     python3 scripts/visor/sintaxis_swift.py --modulos [app/mac]    (sale con 1 si hay errores o nombres repetidos)
     python3 scripts/visor/sintaxis_swift.py --nucleo [app/mac]     (sale con 1 si al núcleo le queda algo del Mac)
     python3 scripts/visor/sintaxis_swift.py --ipad [app]           (sale con 1 si la app del iPad tiene algo mal)
"""
import glob
import os
import re
import sys

import tree_sitter
import tree_sitter_swift

analizador = tree_sitter.Parser(tree_sitter.Language(tree_sitter_swift.language()))
CUERPOS = ('class_body', 'enum_class_body', 'protocol_body', 'function_body', 'computed_property')


def sintaxis(ruta, arbol, fuente):
    errores = []

    def recorrer(nodo):
        if nodo.type == 'ERROR' or nodo.is_missing:
            errores.append(nodo)
        for hijo in nodo.children:
            recorrer(hijo)

    recorrer(arbol.root_node)
    lineas = fuente.decode('utf-8').split('\n')
    for e in errores[:20]:
        fila = e.start_point[0]
        print(f"{ruta}:{fila + 1}: {'ERROR' if e.type == 'ERROR' else 'MISSING ' + e.type}: {lineas[fila].strip()[:140]}")
    print(f'{ruta}: {len(errores)} errores')
    return len(errores)


def declaraciones(ruta, arbol, fuente):
    """(ámbito, clave, línea, si es private) de lo declarado en lo más alto y dentro de cada tipo o extensión"""
    def txt(n):
        return fuente[n.start_byte:n.end_byte].decode('utf-8')

    def cabecera(n):
        cuerpo = next((c for c in n.children if c.type in CUERPOS), None)
        return fuente[n.start_byte:(cuerpo.start_byte if cuerpo else n.end_byte)].decode('utf-8')

    def clave(n):
        cab = cabecera(n)
        estatica = bool(re.search(r'\b(static|class)\s+(func|var|let)\b', cab))
        if n.type in ('function_declaration', 'init_declaration'):
            hijos = n.children
            nombre = 'init' if n.type == 'init_declaration' else next(
                (txt(c) for c in hijos if c.type in ('simple_identifier', 'custom_operator')), '?')
            firma = []
            for c in hijos:
                if c.type != 'parameter':
                    continue
                izq, _, tipo = txt(c).partition(':')
                nombres = izq.split()
                firma.append((nombres[0] if nombres else '', re.sub(r'\s+', '', tipo)))
            flecha = [i for i, c in enumerate(hijos) if c.type == '->']
            vuelta = re.sub(r'\s+', '', txt(hijos[flecha[0] + 1])) if flecha else '()'
            genericos = next((re.sub(r'\s+', '', txt(c)) for c in hijos if c.type == 'type_parameters'), '')
            return ('func', estatica, nombre, genericos, tuple(firma), vuelta)
        if n.type == 'property_declaration':
            m = re.search(r'\b(?:let|var)\s+([A-Za-z_]\w*)', cab)
            return ('nombre', estatica, m.group(1)) if m else None
        if n.type in ('class_declaration', 'protocol_declaration', 'typealias_declaration'):
            m = re.search(r'\b(?:struct|class|enum|actor|protocol|typealias)\s+([A-Za-z_]\w*)', cab)
            return ('nombre', False, m.group(1)) if m and not cab.lstrip().startswith('extension') else None
        return None

    def privada(n):
        return bool(re.search(r'\b(private|fileprivate)\b', cabecera(n).split('{')[0]))

    salida = []
    for n in arbol.root_node.children:
        k = clave(n)
        if k:
            salida.append(('', k, n.start_point[0] + 1, privada(n)))
        if n.type != 'class_declaration':
            continue
        m = re.search(r'\b(?:struct|class|enum|actor|extension)\s+([A-Za-z_][\w.]*)', cabecera(n))
        cuerpo = next((c for c in n.children if c.type in CUERPOS), None)
        if not m or not cuerpo:
            continue
        for h in cuerpo.children:
            k = clave(h)
            if k:
                salida.append((m.group(1), k, h.start_point[0] + 1, privada(h) or privada(n)))
    return salida


def repetidos(nombre_modulo, rutas, decl):
    vistos = {}
    for ruta in rutas:
        for ambito, k, linea, priv in decl[ruta]:
            vistos.setdefault((ambito, k), []).append((ruta, linea, priv))
    malos = 0
    for (ambito, k), sitios in sorted(vistos.items(), key=lambda x: str(x)):
        choques = [(a, b) for i, a in enumerate(sitios) for b in sitios[i + 1:] if a[0] != b[0] and not (a[2] and b[2])]
        if not choques:
            continue
        malos += 1
        que = f"{ambito + '.' if ambito else ''}{k[2]}" + (f"({', '.join(e + ':' + t for e, t in k[4])})" if k[0] == 'func' else '')
        print(f"{nombre_modulo}: nombre repetido {que}: " + '; '.join(f'{r}:{l}' for r, l, _ in sitios))
    print(f'{nombre_modulo}: {malos} nombres repetidos entre ficheros')
    return malos


# 0.57 (F6): el núcleo del visor (sin AppKit; VISOR.md §3) y la vista del Mac (con AppKit), entre los dos todo Visor/. Desde la
# 0.58, la lista del núcleo está en app/ipad/nucleo.txt (la lee también scripts/instalar_ipad.sh): un nombre por renglón,
# sin «.swift»; los renglones con # son comentarios.
def leer_nucleo(ruta):
    nombres = []
    for linea in open(ruta, encoding='utf-8'):
        linea = linea.strip()
        if linea and not linea.startswith('#'):
            nombres.append(linea)
    return nombres


NUCLEO_TXT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'app', 'ipad', 'nucleo.txt')
NUCLEO = leer_nucleo(NUCLEO_TXT)
VISTA_MAC = ['CursorHerramienta', 'EnlacesVista', 'GuardarTemas', 'Lectura', 'LienzoCapas', 'MesaLectura', 'Miniaturas',
             'PruebaFija']
FOUNDATION_NS = {'NSAttributedString', 'NSMutableAttributedString', 'NSLock', 'NSRecursiveLock', 'NSCondition', 'NSNumber',
                 'NSRange', 'NSMakeRange', 'NSMaxRange', 'NSNotFound', 'NSRegularExpression', 'NSString', 'NSMutableString',
                 'NSData', 'NSMutableData', 'NSError', 'NSObject', 'NSNull', 'NSValue', 'NSCache', 'NSURL', 'NSDictionary',
                 'NSArray', 'NSSet', 'NSIndexSet', 'NSDecimalNumber', 'NSTemporaryDirectory', 'NSLocalizedString',
                 'NSEqualRanges', 'NSIntersectionRange', 'NSUnionRange', 'NSCharacterSet', 'NSPredicate', 'NSSortDescriptor'}
MAC_SOLO = re.compile(r'\bimport\s+(AppKit|Cocoa|UIKit|SwiftUI|WebKit|PDFKit|QuartzCore)\b|homeDirectoryForCurrentUser|'
                      r'\bProcess\s*\(\s*\)|NSWorkspace|NSApplication')
DECLARA = re.compile(r'\b(?:struct|class|enum|protocol|typealias|actor)\s+([A-Z][A-Za-z0-9_]*)')


def limpio(texto):
    """Sin comentarios ni textos (aproximado: basta para buscar nombres)"""
    texto = re.sub(r'/\*.*?\*/', lambda m: re.sub(r'[^\n]', ' ', m.group(0)), texto, flags=re.S)
    texto = re.sub(r'"""(?:.|\n)*?"""', lambda m: re.sub(r'[^\n]', ' ', m.group(0)), texto)
    texto = re.sub(r'//[^\n]*', '', texto)
    return re.sub(r'"(?:\\.|[^"\\\n])*"', '""', texto)


def partes(texto):
    """(lo que compila en cualquier sitio, lo que solo compila en el Mac): fuera y dentro de «#if canImport(AppKit)» y
    «#if os(macOS)» hasta su #else, #elseif o #endif"""
    fuera, dentro, pila = [], [], []
    for linea in texto.split('\n'):
        t = linea.strip()
        if t.startswith('#if'):
            pila.append(bool(re.match(r'#if\s+(canImport\(AppKit\)|os\(macOS\))', t)))
            continue
        if t.startswith('#elseif') or t.startswith('#else'):
            if pila:
                pila[-1] = False if pila[-1] else pila[-1]
            continue
        if t.startswith('#endif'):
            if pila:
                pila.pop()
            continue
        (dentro if any(pila) else fuera).append(linea)
    return '\n'.join(fuera), '\n'.join(dentro)


def nucleo(base):
    visor = os.path.join(base, 'Visor')
    todos = sorted(os.path.basename(f)[:-6] for f in glob.glob(os.path.join(visor, '*.swift')))
    malos = 0
    for f in todos:
        if (f in NUCLEO) == (f in VISTA_MAC):
            print(f'núcleo: Visor/{f}.swift tiene que estar en NUCLEO o en VISTA_MAC (sintaxis_swift.py), y solo en una')
            malos += 1
    fuera_del_nucleo = set()
    textos = {}
    for f in todos:
        texto = limpio(open(os.path.join(visor, f + '.swift'), encoding='utf-8').read())
        comun, mac = partes(texto)
        if f in NUCLEO:
            textos[f] = comun
            fuera_del_nucleo |= set(DECLARA.findall(mac))
        else:
            fuera_del_nucleo |= set(DECLARA.findall(texto))
    fuera_del_nucleo |= set(DECLARA.findall(limpio(open(os.path.join(base, 'TCEE.swift'), encoding='utf-8').read())))
    del_nucleo = set()
    for t in textos.values():
        del_nucleo |= set(DECLARA.findall(t))
    solo_fuera = fuera_del_nucleo - del_nucleo
    for f in NUCLEO:
        if f not in textos:
            print(f'núcleo: falta Visor/{f}.swift')
            malos += 1
            continue
        lineas = textos[f].split('\n')
        for i, linea in enumerate(lineas):
            problemas = [m.group(0) for m in MAC_SOLO.finditer(linea)]
            problemas += [n for n in re.findall(r'\bNS[A-Z]\w*', linea) if n not in FOUNDATION_NS]
            problemas += [n for n in re.findall(r'\b[A-Z][A-Za-z0-9_]*', linea) if n in solo_fuera]
            for q in dict.fromkeys(problemas):
                print(f'núcleo: Visor/{f}.swift: «{q}», del Mac, fuera de un bloque #if canImport(AppKit): {linea.strip()[:110]}')
                malos += 1
    print(f'núcleo: {len(NUCLEO)} ficheros, {malos} piezas del Mac fuera de su sitio')
    return malos


# 0.58 (F6): la app del iPad (app/ipad; VISOR.md §13). Lo que puede usar de NS* además de Foundation (lo de UIKit y lo de
# Foundation que no está en FOUNDATION_NS), lo que es solo del Mac, las reglas que copia de MesaLectura (funciones y números)
# y lo que tiene que haber en su Info.plist
IPAD_NS = FOUNDATION_NS | {'NSCoder', 'NSObjectProtocol', 'NSLayoutConstraint', 'NSDirectionalEdgeInsets', 'NSTextAlignment',
                           'NSLineBreakMode', 'NSParagraphStyle', 'NSMutableParagraphStyle', 'NSUnderlineStyle', 'NSShadow',
                           'NSSetUncaughtExceptionHandler', 'NSException', 'NSNotification', 'NSDirectionalRectEdge',
                           'NSKeyValueObservation', 'NSLayoutAnchor', 'NSLayoutDimension',
                           'NSFileCoordinator'}     # 0.61.1: leer y escribir en iCloud Drive, coordinado (Foundation)
MAC_SOLO_IPAD = re.compile(r'\bimport\s+(AppKit|Cocoa|WebKit|PDFKit)\b|homeDirectoryForCurrentUser|\bProcess\s*\(\s*\)')
# Por fichero de app/ipad: las funciones copiadas de MesaLectura y sus números (static let), que tienen que seguir iguales
COPIAS_MAC = {
    'PedidosTactil.swift': (['escalaPequena', 'sobranAlLlegar', 'ordenDibujos', 'mejorQueCabe', 'siguienteParaPedir',
                             'posicionReabierta'],
                            ['ladoPequeno', 'enVueloMaximo', 'buenasEnVueloMaximo', 'pantallasLejos', 'pausaPellizco',
                             'encogerMaximo']),
    # 0.59: seleccionar, copiar, buscar y los enlaces
    'TextoTactil.swift': (['textoDeSeleccion', 'sinLetras', 'primerHallado', 'pasoHallado'],
                          ['paginasPorTanda', 'maximoHallados', 'paginasConLetras', 'paginasConBordes', 'paginasConEnlaces',
                           'anchoPrevia', 'margenSalto']),
}
MARCAS_PLIST = ['__VERSION__', '__MINIMO__', '__PLATAFORMA__', '__PLATAFORMA_DT__', '__SDK_NOMBRE__', '__SDK_VERSION__',
                '__PDFIUM__']


def funciones(fuente):
    """De un fichero Swift, el texto de cada función (sin comentarios y con los blancos juntos), por su nombre"""
    arbol = analizador.parse(fuente)
    res = {}

    def recorrer(n):
        if n.type == 'function_declaration':
            nombre = next((fuente[c.start_byte:c.end_byte].decode('utf-8') for c in n.children
                           if c.type == 'simple_identifier'), None)
            if nombre:
                texto = limpio(fuente[n.start_byte:n.end_byte].decode('utf-8'))
                res.setdefault(nombre, []).append(re.sub(r'\s+', ' ', texto).strip())
        for c in n.children:
            recorrer(c)

    recorrer(arbol.root_node)
    return res


def constantes(texto):
    """Las «static let nombre[: Tipo] = valor» de un texto ya limpio, por su nombre (el resto del renglón, sin blancos)"""
    res = {}
    for m in re.finditer(r'\bstatic\s+let\s+([A-Za-z_]\w*)\s*((?::[^=\n]+)?=[^\n]*)', texto):
        res.setdefault(m.group(1), re.sub(r'\s+', '', m.group(2)))
    return res


def ipad(base):
    import plistlib
    mac = os.path.join(base, 'mac')
    carpeta = os.path.join(base, 'ipad')
    rutas_ipad = sorted(glob.glob(os.path.join(carpeta, '*.swift')))
    malos = 0
    if not rutas_ipad:
        print(f'ipad: no hay ficheros en {carpeta}')
        return 1
    # el núcleo de nucleo.txt, que exista
    rutas_nucleo = []
    for f in NUCLEO:
        r = os.path.join(mac, 'Visor', f + '.swift')
        if os.path.isfile(r):
            rutas_nucleo.append(r)
        else:
            print(f'ipad: nucleo.txt nombra Visor/{f}.swift, que no existe')
            malos += 1
    # sintaxis y nombres repetidos en el módulo del iPad (el núcleo entero, también sus bloques del Mac: así no se repite
    # ningún nombre aunque solo compile en uno de los dos)
    decl = {}
    for ruta in rutas_nucleo + rutas_ipad:
        fuente = open(ruta, 'rb').read()
        arbol = analizador.parse(fuente)
        if ruta in rutas_ipad:
            malos += sintaxis(ruta, arbol, fuente)
        decl[ruta] = declaraciones(ruta, arbol, fuente)
    malos += repetidos('ipad', rutas_nucleo + rutas_ipad, decl)
    # los tipos que solo existen en el Mac: la vista del Mac, TCEE.swift y los bloques del Mac del núcleo
    solo_mac = set()
    del_modulo = set()
    for f in VISTA_MAC:
        r = os.path.join(mac, 'Visor', f + '.swift')
        if os.path.isfile(r):
            solo_mac |= set(DECLARA.findall(limpio(open(r, encoding='utf-8').read())))
    tcee = os.path.join(mac, 'TCEE.swift')
    if os.path.isfile(tcee):
        solo_mac |= set(DECLARA.findall(limpio(open(tcee, encoding='utf-8').read())))
    for r in rutas_nucleo:
        comun, del_mac = partes(limpio(open(r, encoding='utf-8').read()))
        del_modulo |= set(DECLARA.findall(comun))
        solo_mac |= set(DECLARA.findall(del_mac))
    textos = {r: limpio(open(r, encoding='utf-8').read()) for r in rutas_ipad}
    for t in textos.values():
        del_modulo |= set(DECLARA.findall(t))
    solo_mac -= del_modulo
    principales = 0
    for r, t in textos.items():
        nombre = os.path.relpath(r, base)
        principales += len(re.findall(r'(?m)^\s*@main\b', t))
        for i, linea in enumerate(t.split('\n')):
            problemas = [m.group(0) for m in MAC_SOLO_IPAD.finditer(linea)]
            problemas += [n for n in re.findall(r'\bNS[A-Z]\w*', linea) if n not in IPAD_NS]
            problemas += [n for n in re.findall(r'\b[A-Z][A-Za-z0-9_]*', linea) if n in solo_mac]
            for q in dict.fromkeys(problemas):
                print(f'ipad: {nombre}:{i + 1}: «{q}» es del Mac: {linea.strip()[:110]}')
                malos += 1
    if principales != 1:
        print(f'ipad: tiene que haber un @main en app/ipad, y hay {principales}')
        malos += 1
    # las reglas copiadas de MesaLectura (PedidosTactil.swift y, desde la 0.59, TextoTactil.swift), iguales que en el Mac
    ml = os.path.join(mac, 'Visor', 'MesaLectura.swift')
    for fichero, (copias, numeros) in COPIAS_MAC.items():
        pt = os.path.join(carpeta, fichero)
        tipo = fichero[:-6]
        if not (os.path.isfile(ml) and os.path.isfile(pt)):
            print(f'ipad: faltan MesaLectura.swift o {fichero} para comparar las reglas copiadas')
            malos += 1
            continue
        fm, fi = funciones(open(ml, 'rb').read()), funciones(open(pt, 'rb').read())
        for n in copias:
            if fm.get(n) != fi.get(n) or len(fm.get(n, [])) != 1:
                print(f'ipad: {tipo}.{n} no es igual que MesaLectura.{n} (o falta en uno de los dos)')
                malos += 1
        cm = constantes(limpio(open(ml, encoding='utf-8').read()))
        ci = constantes(limpio(open(pt, encoding='utf-8').read()))
        for n in numeros:
            if n not in cm or cm.get(n) != ci.get(n):
                print(f'ipad: {tipo}.{n} ({ci.get(n)}) no es igual que MesaLectura.{n} ({cm.get(n)})')
                malos += 1
    # Info.plist: un plist, con sus marcas y la escena declarada con @objc
    plantilla = os.path.join(carpeta, 'Info.plist')
    try:
        crudo = open(plantilla, encoding='utf-8').read()
        for m in MARCAS_PLIST:
            if m not in crudo:
                print(f'ipad: a Info.plist le falta {m}')
                malos += 1
        datos = plistlib.loads(re.sub(r'__[A-Z_]+__', 'x', crudo).encode('utf-8'))
        escena = datos['UIApplicationSceneManifest']['UISceneConfigurations']['UIWindowSceneSessionRoleApplication'][0]
        clase = escena['UISceneDelegateClassName']
        if not any(re.search(r'@objc\(' + re.escape(clase) + r'\)', t) for t in textos.values()):
            print(f'ipad: Info.plist nombra la escena {clase} y ningún fichero la declara con @objc({clase})')
            malos += 1
        for clave, valor in [('CFBundleExecutable', 'TCEE'), ('CFBundlePackageType', 'APPL')]:
            if datos.get(clave) != valor:
                print(f'ipad: Info.plist: {clave} tiene que ser {valor}')
                malos += 1
        if 2 not in datos.get('UIDeviceFamily', []) or 'UILaunchScreen' not in datos:
            print('ipad: Info.plist: falta UIDeviceFamily con el 2 (iPad) o UILaunchScreen')
            malos += 1
    except Exception as e:      # noqa: BLE001 (cualquier fallo al leerlo es un fallo de la plantilla)
        print(f'ipad: Info.plist no se puede leer como plist con lo que necesita la app: {e!r}')
        malos += 1
    print(f'ipad: {len(rutas_ipad)} ficheros de app/ipad y {len(rutas_nucleo)} del núcleo, {malos} problemas')
    return malos


argumentos = sys.argv[1:]
if argumentos and argumentos[0] == '--ipad':
    sys.exit(1 if ipad(argumentos[1] if len(argumentos) > 1 else 'app') else 0)
if argumentos and argumentos[0] == '--nucleo':
    sys.exit(1 if nucleo(argumentos[1] if len(argumentos) > 1 else 'app/mac') else 0)
modulos = bool(argumentos) and argumentos[0] == '--modulos'
if modulos:
    base = argumentos[1] if len(argumentos) > 1 else 'app/mac'
    visor = sorted(glob.glob(os.path.join(base, 'Visor', '*.swift')))
    pruebas = sorted(glob.glob(os.path.join(base, 'Pruebas', '*.swift')))
    app = [os.path.join(base, 'TCEE.swift')] + visor
    rutas = app + pruebas
else:
    rutas = argumentos
total = 0
decl = {}
for ruta in rutas:
    fuente = open(ruta, 'rb').read()
    arbol = analizador.parse(fuente)
    total += sintaxis(ruta, arbol, fuente)
    decl[ruta] = declaraciones(ruta, arbol, fuente)
if modulos:
    total += repetidos('app', app, decl) + repetidos('pruebas', visor + pruebas, decl)
sys.exit(1 if total else 0)
