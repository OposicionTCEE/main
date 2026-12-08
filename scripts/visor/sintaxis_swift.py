#!/usr/bin/env python3
"""Comprueba la sintaxis de ficheros Swift sin compilador (en la nube no hay ni macOS ni swiftc): los analiza con tree-sitter
y lista los nodos ERROR o MISSING. No comprueba tipos ni nombres: eso solo lo hace swiftc en el Mac, al instalar
(VISOR.md §11). Necesita: pip install tree-sitter tree-sitter-swift (con --break-system-packages si hace falta).

Uso: python3 scripts/visor/sintaxis_swift.py FICHERO.swift [...]   (sale con 1 si algún fichero tiene errores)
"""
import sys

import tree_sitter
import tree_sitter_swift

analizador = tree_sitter.Parser(tree_sitter.Language(tree_sitter_swift.language()))
total = 0
for ruta in sys.argv[1:]:
    fuente = open(ruta, 'rb').read()
    errores = []

    def recorrer(nodo):
        if nodo.type == 'ERROR' or nodo.is_missing:
            errores.append(nodo)
        for hijo in nodo.children:
            recorrer(hijo)

    recorrer(analizador.parse(fuente).root_node)
    lineas = fuente.decode('utf-8').split('\n')
    for e in errores[:20]:
        fila = e.start_point[0]
        print(f"{ruta}:{fila + 1}: {'ERROR' if e.type == 'ERROR' else 'MISSING ' + e.type}: {lineas[fila].strip()[:140]}")
    print(f'{ruta}: {len(errores)} errores')
    total += len(errores)
sys.exit(1 if total else 0)
