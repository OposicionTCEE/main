#!/usr/bin/env python3
"""Resume las líneas «medida …» del registro de la Mesa (~/.tcee/mesa.log), que apunta la app desde la 0.15 (VISOR.md §9):
abrir, primer dibujo, desplazar, seleccionar y cerrar. Sirve para el listón del visor de Apple y, con las mismas
definiciones, para comparar después el visor propio.

Uso: python3 -I scripts/visor/medidas_registro.py RUTA_DEL_REGISTRO [--desde "2026-12-08 23:00"] [--hasta "…"]
"""
import argparse
import re
import statistics
import sys

LINEA = re.compile(r'^(\d{4}-\d\d-\d\d \d\d:\d\d:\d\d\.\d{3}) medida (\w+(?: \w+)?) doc=(\d+)(?: páginas=(\d+))?(?: ([\d.]+) MB)?: (.*)$')
MS = r'([\d.]+) ms'
MEMORIA = r'memoria ([\d.]+) MB'
RESUMEN = re.compile(r'n=(\d+)(?:, p50 ' + MS + r', p95 ' + MS + r', peor ' + MS + r')?')


def numero(patron, texto, defecto=None):
    m = re.search(patron, texto)
    return float(m.group(1)) if m else defecto


def resumen(texto):
    """«n=12, p50 3.1 ms, p95 9.8 ms, peor 14.0 ms» → (n, p50, p95, peor)."""
    m = RESUMEN.search(texto)
    if not m:
        return None
    n = int(m.group(1))
    return (n, float(m.group(2)), float(m.group(3)), float(m.group(4))) if n else (0, None, None, None)


def mediana(xs):
    xs = [x for x in xs if x is not None]
    return statistics.median(xs) if xs else None


def f(x, unidad=' ms'):
    return '—' if x is None else f'{x:.1f}{unidad}'


def leer(ruta, desde=None, hasta=None):
    filas = []
    with open(ruta, encoding='utf-8', errors='replace') as fichero:
        for linea in fichero:
            m = LINEA.match(linea.rstrip('\n'))
            if not m:
                continue
            cuando = m.group(1)
            if (desde and cuando < desde) or (hasta and cuando > hasta):
                continue
            filas.append({'cuando': cuando, 'tipo': m.group(2), 'doc': int(m.group(3)),
                          'paginas': int(m.group(4)) if m.group(4) else None,
                          'mb': float(m.group(5)) if m.group(5) else None, 'resto': m.group(6)})
    return filas


def informe(filas):
    out = []
    abrir = [r for r in filas if r['tipo'] == 'abrir']
    if abrir:
        out.append('Abrir (ms): cargar · preparar · mostrar · primera vista · memoria')
        for r in abrir:
            t = r['resto']
            partes = [f(numero(nombre + ' ' + MS, t), '') for nombre in ('cargar', 'preparar', 'mostrar', 'primera vista')]
            modo = ' (modo de medida)' if 'modo de medida' in t else ''
            out.append(f"  {r['cuando'][11:19]} doc={r['doc']} {r['paginas']} pág. {r['mb']} MB: {' · '.join(partes)} · "
                       f"{numero(MEMORIA, t)} MB{modo}")
    primeros = [r for r in filas if r['tipo'] == 'primer dibujo']
    if primeros:
        out.append('Primer dibujo tras pedir abrir: ' + ', '.join(f"doc={r['doc']} {f(numero(MS, r['resto']))}" for r in primeros))
    rachas = [r for r in filas if r['tipo'] == 'desplazar']
    if rachas:
        dur = [numero(r'([\d.]+) s,', r['resto'], 0) for r in rachas]
        cambios = [numero(r'(\d+) cambios', r['resto'], 0) for r in rachas]
        tirones = [numero(r'tirones \(> 50 ms\): (\d+)', r['resto'], 0) for r in rachas]
        peor = [numero(r'peor hueco ' + MS, r['resto'], 0) for r in rachas]
        out.append(f'Desplazar: {len(rachas)} rachas, {sum(dur):.1f} s, {int(sum(cambios))} cambios, {int(sum(tirones))} tirones (> 50 ms), '
                   f'peor hueco {max(peor):.1f} ms')
        dib = [resumen(r['resto'].split('dibujos', 1)[1]) for r in rachas if 'dibujos' in r['resto']]
        dib = [d for d in dib if d and d[0]]
        if dib:
            out.append(f'  dibujos de PDFKit en las rachas: {sum(d[0] for d in dib)}; mediana de los p50 {f(mediana(d[1] for d in dib))}, '
                       f'peor p95 {f(max(d[2] for d in dib))}, peor {f(max(d[3] for d in dib))}')
    sel = [r for r in filas if r['tipo'] == 'seleccionar']
    if sel:
        visor = [resumen(r['resto'].split('visor', 1)[1].split(';')[0]) for r in sel]
        espera = [resumen(r['resto'].split('espera del evento', 1)[1]) for r in sel]
        out.append(f'Seleccionar: {len(sel)} arrastres; visor: mediana de los p50 {f(mediana(v[1] for v in visor if v))}, '
                   f'peor {f(max((v[3] for v in visor if v and v[3] is not None), default=None))}; espera del evento: mediana de los p50 '
                   f'{f(mediana(e[1] for e in espera if e))}, peor {f(max((e[3] for e in espera if e and e[3] is not None), default=None))}')
    cerrar = [r for r in filas if r['tipo'] == 'cerrar']
    if cerrar:
        memorias = [numero(MEMORIA, r['resto']) for r in cerrar]
        out.append('Memoria un segundo después de cerrar: ' + ' → '.join(f'{m} MB' for m in memorias))
        dib = [resumen(r['resto'].split('dibujos', 1)[1].split(';')[0]) for r in cerrar if 'dibujos' in r['resto']]
        dib = [d for d in dib if d and d[0]]
        if dib:
            out.append(f'  dibujos de PDFKit hasta cada cierre: {sum(d[0] for d in dib)}; mediana de los p50 {f(mediana(d[1] for d in dib))}, '
                       f'peor p95 {f(max(d[2] for d in dib))}, peor {f(max(d[3] for d in dib))}')
    return '\n'.join(out) if out else 'No hay líneas «medida» en ese tramo.'


def main():
    ap = argparse.ArgumentParser(description='Resume las medidas del visor del registro de la Mesa (VISOR.md §9)')
    ap.add_argument('registro')
    ap.add_argument('--desde')
    ap.add_argument('--hasta')
    a = ap.parse_args()
    print(informe(leer(a.registro, a.desde, a.hasta)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
