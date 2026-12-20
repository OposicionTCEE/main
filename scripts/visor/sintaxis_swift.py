#!/usr/bin/env python3
"""Comprueba la sintaxis de ficheros Swift sin compilador (en la nube no hay ni macOS ni swiftc): los analiza con tree-sitter
y lista los nodos ERROR o MISSING. No comprueba tipos: eso solo lo hace swiftc en el Mac, al instalar (VISOR.md §11).
Necesita: pip install tree-sitter tree-sitter-swift (con --break-system-packages si hace falta).

Con --modulos, todos los ficheros de app/mac y, además, los nombres repetidos entre ficheros que se compilan juntos (la app:
TCEE.swift y Visor; las pruebas: Visor y Pruebas): dos funciones con el mismo nombre, las mismas etiquetas y los mismos tipos
(el valor por defecto no cuenta), o dos tipos o variables con el mismo nombre, en ficheros distintos y no las dos private,
en lo más alto o dentro del mismo tipo. swiftc dice «invalid redeclaration» (VISOR.md §4, I2): así se paró la instalación
de la 0.48 el 20/12/2026, por un cerca() de PruebasMarcas.swift que ya estaba en PruebasCoordenadas.swift.

Uso: python3 scripts/visor/sintaxis_swift.py FICHERO.swift [...]   (sale con 1 si algún fichero tiene errores)
     python3 scripts/visor/sintaxis_swift.py --modulos [app/mac]    (sale con 1 si hay errores o nombres repetidos)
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


argumentos = sys.argv[1:]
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
