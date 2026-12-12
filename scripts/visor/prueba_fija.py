#!/usr/bin/env python3
"""Compara los resultados de la prueba fija del visor (0.36; main/VISOR.md §9, «Prueba fija»).

La app deja cada resultado en ~/.tcee/visor/pruebas/<fecha>-<versión>.json (Visor/PruebaFija.swift). Este programa los
pone en una tabla, una columna por prueba (la más reciente, a la derecha), con lo que decide si una versión o un lienzo
es mejor: procesador, memoria, vueltas largas al alejar, atascos y páginas en blanco; desde la 0.42, también cómo estaba el
Mac (bajo consumo y calor). Solo lee; sin bibliotecas de fuera.

Uso: python3 -I scripts/visor/prueba_fija.py [--carpeta DIR] [--ultimas N] [--fases]
"""

import argparse
import json
import os
import sys


def cargar(carpeta):
    pruebas = []
    if not os.path.isdir(carpeta):
        return pruebas
    for nombre in sorted(os.listdir(carpeta)):
        if not nombre.endswith(".json"):
            continue
        try:
            with open(os.path.join(carpeta, nombre), encoding="utf-8") as f:
                datos = json.load(f)
        except (OSError, ValueError) as e:
            print(f"(no se pudo leer {nombre}: {e})", file=sys.stderr)
            continue
        datos["_fichero"] = nombre
        pruebas.append(datos)
    pruebas.sort(key=lambda d: d.get("fecha", ""))
    return pruebas


def fase(d, nombre):
    for f in d.get("fases", []):
        if f.get("nombre") == nombre:
            return f
    return {}


def total(d, clave):
    return sum(f.get(clave, 0) for f in d.get("fases", []))


def maximo(d, clave):
    valores = [f.get(clave, 0) for f in d.get("fases", [])]
    return max(valores) if valores else 0


def mac(d):
    """0.42: cómo estaba el Mac al empezar y al acabar (bajo consumo y calor); antes de la 0.42 no se apuntaba"""
    if "calorAlEmpezar" not in d:
        return "—"
    si = lambda x: "sí" if x else "no"
    return (f"{si(d.get('bajoConsumoAlEmpezar'))}→{si(d.get('bajoConsumoAlAcabar'))}, "
            f"{d.get('calorAlEmpezar', '?')}→{d.get('calorAlAcabar', '?')}")


def filas(d, con_fases):
    al = fase(d, "alejar")
    r = [
        ("versión", d.get("version", "?")),
        ("lienzo", d.get("lienzo", "?")),
        ("fecha", d.get("fecha", "?").replace("T", " ")),
        ("válida", "sí" if d.get("valida") else "no: " + d.get("motivo", "")),
        ("procesador de la app (s)", f"{total(d, 'procesador'):.1f}"),
        ("procesador del Mac (s)", f"{total(d, 'procesadorMac'):.1f}"),
        ("en uso máx (MB)", f"{d.get('baseEnUso', 0) + maximo(d, 'enUsoMax'):.0f}"),
        ("huella máx (MB)", f"{d.get('baseHuella', 0) + maximo(d, 'huellaMax'):.0f}"),
        ("retenido máx (MB)", f"{maximo(d, 'retenidoMax'):.0f}"),
        ("alejar: vueltas largas", str(al.get("vueltasLargas", 0))),
        ("alejar: peor vuelta (ms)", f"{al.get('peorVuelta', 0):.0f}"),
        ("atascos", str(total(d, "atascos"))),
        ("vueltas de más de un fotograma", str(total(d, "lentas"))),
        ("páginas en blanco", str(total(d, "enBlanco"))),
        ("quieto: huella / en uso (MB)", f"{d.get('quietoHuella', 0):.0f} / {d.get('quietoEnUso', 0):.0f}"),
        ("cerrado: huella / en uso (MB)", f"{d.get('cerradoHuella', 0):.0f} / {d.get('cerradoEnUso', 0):.0f}"),
        ("pantalla, preparado", f"×{d.get('pantalla', 0):.0f}" + (f" ({d['nombrePantalla']})" if d.get("nombrePantalla") else "")
         + f", {'sí' if d.get('preparado') else 'no'}"),
        ("Mac: bajo consumo, calor", mac(d)),
    ]
    if con_fases:
        for f in d.get("fases", []):
            n = f.get("nombre", "?")
            r.append((f"{n}: procesador app / Mac (s)", f"{f.get('procesador', 0):.1f} / {f.get('procesadorMac', 0):.1f}"))
            r.append((f"{n}: en uso / retenido máx (MB)", f"+{f.get('enUsoMax', 0):.0f} / {f.get('retenidoMax', 0):.0f}"))
            r.append((f"{n}: vueltas largas, peor (ms)", f"{f.get('vueltasLargas', 0)}, {f.get('peorVuelta', 0):.0f}"))
            r.append((f"{n}: atascos, en blanco", f"{f.get('atascos', 0)}, {f.get('enBlanco', 0)}"))
            r.append((f"{n}: >1 fotograma: n (atender/nuestro/lienzo/CA/resto ms)",
                      f"{f.get('lentas', 0)} ({f.get('lentasAtender', 0):.0f}/{f.get('lentasNuestro', 0):.0f}/"
                      f"{f.get('lentasDibujo', 0):.0f}/{f.get('lentasCA', 0):.0f}/{f.get('lentasOtras', 0):.0f})"))
    return r


def tabla(pruebas, con_fases):
    columnas = [filas(d, con_fases) for d in pruebas]
    nombres = [n for n, _ in columnas[0]]
    ancho0 = max(len(n) for n in nombres)
    anchos = [max(len(v) for _, v in c) for c in columnas]
    lineas = []
    for i, n in enumerate(nombres):
        celdas = [c[i][1].rjust(anchos[j]) for j, c in enumerate(columnas)]
        lineas.append(n.ljust(ancho0) + "  " + "  ".join(celdas))
    return "\n".join(lineas)


def main(argv=None):
    p = argparse.ArgumentParser(description="Compara los resultados de la prueba fija del visor.")
    p.add_argument("--carpeta", default=os.path.expanduser("~/.tcee/visor/pruebas"))
    p.add_argument("--ultimas", type=int, default=4, help="cuántas pruebas, las más recientes (por defecto, 4)")
    p.add_argument("--fases", action="store_true", help="también una fila por fase")
    a = p.parse_args(argv)
    pruebas = cargar(a.carpeta)
    if not pruebas:
        print(f"No hay resultados de la prueba fija en {a.carpeta}.")
        return 0
    print(tabla(pruebas[-max(1, a.ultimas):], a.fases))
    return 0


if __name__ == "__main__":
    sys.exit(main())
