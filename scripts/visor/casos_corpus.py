#!/usr/bin/env python3
"""Genera motor.json: lo que el PDFium de la nube da con los PDF del corpus del usuario, para que las pruebas al instalar
lo comparen con el motor de la app en el Mac (app/mac/Pruebas/PruebasCorpus.swift; VISOR.md §8). Desde la 0.17.

Para cada documento de corpus.json cuya suma sha256 coincide: número de páginas, tamaño visto de todas
(FPDF_GetPageSizeByIndexF) y, de unas páginas de muestra (primera, de en medio, última y las de los casos de
seleccion.json; como mucho seis), la caja y el giro, cuántas letras hay y cuántas son generadas, guiones o con error de
Unicode, una huella de todas (FNV-1a de 64 bits sobre código y marcas, la misma que huellaLetras en Swift), unas letras de
ejemplo con sus cajas y qué letra toca una serie de puntos con las tolerancias 5 y 20 (los de casos_motor.py). Desde la
0.18, también el índice entero, si tiene texto en sus seis primeras páginas y, de cada página de muestra, sus enlaces y
hasta tres búsquedas sacadas de su texto (con scripts/visor/busqueda.py).
Cada letra de ejemplo dice si su fuente va incrustada (si no, el Mac puede dibujarla con otra fuente y sus cajas no se
comparan: VISOR.md §10), y cada muestra cuántas letras de la página la tienen sin incrustar.

motor.json lleva letras de los documentos del usuario: va en ~/.tcee/corpus/ del Mac, junto a los PDF, y nunca a git.
Hay que correrlo con el Python de scripts/visor/pdfium_nube.sh (se para si el PDFium no es el de la app).

Uso: /tmp/venv-pdfium/bin/python -I scripts/visor/casos_corpus.py CARPETA [--salida RUTA]
     CARPETA: una copia de ~/.tcee/corpus (corpus.json, seleccion.json y los PDF).
"""
import argparse
import ctypes
import datetime
import hashlib
import json
import os
import sys
import unicodedata

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))     # casos_motor.py, de esta misma carpeta
import casos_motor  # noqa: E402
import busqueda  # noqa: E402

import pypdfium2 as pdfium  # noqa: E402
import pypdfium2.raw as pdfium_c  # noqa: E402

MUESTRAS_MAX = 6
EJEMPLOS = 24


def huella(letras):
    """FNV-1a de 64 bits sobre cada letra: código (4 bytes, orden pequeño) y marcas (1 generada, 2 guion, 4 error)."""
    h = 0xcbf29ce484222325
    for l in letras:
        datos = l['codigo'].to_bytes(4, 'little') + bytes([(1 if l['generada'] else 0) | (2 if l['guion'] else 0)
                                                           | (4 if l['error'] else 0)])
        for b in datos:
            h ^= b
            h = (h * 0x100000001b3) & 0xFFFFFFFFFFFFFFFF
    return f'{h:016x}'


def suma(ruta):
    h = hashlib.sha256()
    with open(ruta, 'rb') as f:
        for trozo in iter(lambda: f.read(1 << 20), b''):
            h.update(trozo)
    return h.hexdigest()


def r3(v):
    return round(float(v), 3)


def incrustada(tp, i):
    """Si la fuente de la letra i va dentro del PDF. Las generadas no tienen fuente: cuentan como incrustadas (su caja
    es un punto puesto con el avance de la letra anterior, que sale de los anchos del PDF)."""
    objeto = pdfium_c.FPDFText_GetTextObject(tp, i)
    if not objeto:
        return True
    fuente = pdfium_c.FPDFTextObj_GetFont(objeto)
    return bool(fuente) and pdfium_c.FPDFFont_GetIsEmbedded(fuente) == 1


def consultas_de(letras):
    """Hasta tres cosas que buscar en una página, sacadas de su texto: una palabra con tilde escrita sin ella y en
    mayúsculas, una palabra partida con guion escrita entera y dos palabras a los lados de un salto de renglón; si no
    hay, una palabra larga en mayúsculas."""
    palabras, actual = [], None          # [primera, última, texto, partida, con tilde]
    for i, l in enumerate(letras):
        e = busqueda.escalar(l['codigo'])
        if l['guion'] and actual is not None:
            actual[3] = True
            continue
        if not l['generada'] and e is not None and e.isalpha():
            if actual is None:
                actual = [i, i, '', False, False]
            actual[1] = i
            actual[2] += e
            actual[4] = actual[4] or ord(e) > 127
            continue
        if actual is not None:
            palabras.append(actual)
            actual = None
    if actual is not None:
        palabras.append(actual)

    def sin_tildes(t):
        return ''.join(c for c in unicodedata.normalize('NFD', t) if not unicodedata.combining(c))

    res = []
    con_tilde = next((p for p in palabras if p[4] and len(p[2]) >= 5), None)
    if con_tilde:
        res.append(sin_tildes(con_tilde[2]).upper())
    partida = next((p for p in palabras if p[3] and len(p[2]) >= 4), None)
    if partida:
        res.append(partida[2].lower())
    for p, q in zip(palabras, palabras[1:]):
        entre = letras[p[1] + 1:q[0]]
        if (len(p[2]) >= 3 and len(q[2]) >= 3 and entre and any(l['generada'] and l['codigo'] in (10, 13) for l in entre)
                and all(l['generada'] or busqueda.escalar(l['codigo']) in (None, ' ') for l in entre)):
            res.append(p[2] + ' ' + q[2])
            break
    if len(res) < 2:
        larga = next((p for p in palabras if len(p[2]) >= 6 and p[2].upper() not in res), None)
        if larga:
            res.append(larga[2].upper())
    return res[:3]


def muestra(doc, k):
    pag = casos_motor.leer_pagina(doc, k)
    letras = pag['letras']
    tp = pag['tp']
    n = len(letras)
    elegidas = list(range(0, n, max(1, n // EJEMPLOS)))[:EJEMPLOS + 1] if n else []
    for marca in ('generada', 'guion', 'error'):         # al menos una de cada marca, si la página la tiene
        i = next((j for j, l in enumerate(letras) if l[marca]), None)
        if i is not None and i not in elegidas:
            elegidas.append(i)
    ejemplos = []
    for i in sorted(elegidas):
        l = letras[i]
        ejemplos.append(dict(
            i=i, codigo=l['codigo'],
            marcas=('g' if l['generada'] else '') + ('h' if l['guion'] else '') + ('e' if l['error'] else ''),
            caja=[r3(v) for v in l['caja']], holgada=[r3(v) for v in l['holgada']],
            origen=[r3(v) for v in l['origen']], angulo=round(float(l['angulo']), 5), tamano=r3(l['tamano']),
            incrustada=incrustada(tp, i)))
    puntos = []
    for x, y in casos_motor.puntos_de_prueba(pag):
        for t in casos_motor.TOLERANCIAS:
            i = pdfium_c.FPDFText_GetCharIndexAtPos(tp, x, y, t, t)
            puntos.append(dict(x=x, y=y, t=t, letra=int(i)))
    sin_incrustar = sum(1 for i, l in enumerate(letras) if not l['generada'] and not incrustada(tp, i))
    pdfium_c.FPDFText_ClosePage(tp)
    enlaces = []
    for e in casos_motor.enlaces(doc.raw, pag['objeto'].raw):
        ac = e['accion']
        dest = ac.get('destino') or {}
        enlaces.append(dict(caja=[r3(v) for v in e['caja']], tipo=ac['tipo'], pagina=dest.get('pagina', -1),
                            x=None if dest.get('x') is None else r3(dest['x']),
                            y=None if dest.get('y') is None else r3(dest['y']),
                            texto=ac.get('texto', ''), sigue=casos_motor.se_sigue(ac)))
    busquedas = []
    for q in consultas_de(letras):
        hallados = busqueda.buscar(q, letras)
        busquedas.append(dict(consulta=q, total=len(hallados),
                              hallazgos=[[pri, ult, len(cj)] for pri, ult, cj in hallados[:50]]))
    return dict(pagina=k, caja=[r3(v) for v in pag['caja']], giro=pag['giro'], letras=n,
                generadas=sum(1 for l in letras if l['generada']), guiones=sum(1 for l in letras if l['guion']),
                errores=sum(1 for l in letras if l['error']), sin_incrustar=sin_incrustar, huella=huella(letras),
                ejemplos=ejemplos, puntos=puntos, enlaces=enlaces, busquedas=busquedas)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('carpeta', help='copia de ~/.tcee/corpus')
    ap.add_argument('--salida', help='dónde escribir motor.json (por defecto, en la carpeta)')
    a = ap.parse_args()

    if str(pdfium.PDFIUM_INFO) != casos_motor.version_fijada():
        sys.exit(f'Este PDFium es {pdfium.PDFIUM_INFO} y la app usa {casos_motor.version_fijada()} (app/mac/pdfium.conf): '
                 'corre el script con el Python de scripts/visor/pdfium_nube.sh.')

    with open(os.path.join(a.carpeta, 'corpus.json'), encoding='utf-8') as f:
        corpus = json.load(f)
    casos = []
    ruta_sel = os.path.join(a.carpeta, 'seleccion.json')
    if os.path.exists(ruta_sel):
        with open(ruta_sel, encoding='utf-8') as f:
            casos = json.load(f).get('casos', [])

    documentos = []
    for d in corpus['documentos']:
        ruta = os.path.join(a.carpeta, d['fichero'])
        if not os.path.exists(ruta):
            print(f'  {d["id"]}: falta en la carpeta; se deja fuera')
            continue
        if suma(ruta) != d['sha256']:
            print(f'  {d["id"]}: no coincide con su suma de corpus.json; se deja fuera')
            continue
        doc = pdfium.PdfDocument(ruta)
        n = len(doc)
        tamanos = []
        for k in range(n):
            tam = pdfium_c.FS_SIZEF()
            if not pdfium_c.FPDF_GetPageSizeByIndexF(doc.raw, k, ctypes.byref(tam)):
                sys.exit(f'{d["id"]}: FPDF_GetPageSizeByIndexF falla en la página {k + 1}')
            tamanos.append([r3(tam.width), r3(tam.height)])
        paginas = {1, (n + 1) // 2, n} | {c['pagina'] for c in casos if c.get('doc') == d['id'] and 1 <= c['pagina'] <= n}
        paginas = sorted(p for p in paginas if p >= 1)[:MUESTRAS_MAX]
        muestras = [muestra(doc, k) for k in paginas]
        entradas = []
        for e in casos_motor.indice(doc.raw):
            dest = e['destino'] or {}
            entradas.append(dict(titulo=e['titulo'], nivel=e['nivel'], pagina=dest.get('pagina', -1),
                                 x=None if dest.get('x') is None else r3(dest['x']),
                                 y=None if dest.get('y') is None else r3(dest['y'])))
        primeras = {}
        for k in range(1, min(n, 6) + 1):
            pk = casos_motor.leer_pagina(doc, k)
            pdfium_c.FPDFText_ClosePage(pk.pop('tp'))
            primeras[k] = pk['letras']
        tiene = casos_motor.tiene_texto(primeras, 1, 6) if n else True
        doc.close()
        documentos.append(dict(id=d['id'], fichero=d['fichero'], sha256=d['sha256'], paginas=n, tamanos=tamanos,
                               muestras=muestras, indice=entradas, tiene_texto=tiene))
        letras = sum(m['letras'] for m in muestras)
        sin_incrustar = sum(m['sin_incrustar'] for m in muestras)
        print(f'  {d["id"]}: {n} páginas; muestras {paginas}: {letras} letras ({sin_incrustar} con la fuente sin '
              f'incrustar), {sum(len(m["ejemplos"]) for m in muestras)} de ejemplo, '
              f'{sum(len(m["puntos"]) for m in muestras)} puntos, {sum(len(m["enlaces"]) for m in muestras)} enlaces, '
              f'búsquedas {[(b["consulta"], b["total"]) for m in muestras for b in m["busquedas"]]}; índice '
              f'{len(entradas)}; texto {"sí" if tiene else "no"}')

    salida = a.salida or os.path.join(a.carpeta, 'motor.json')
    datos = dict(creado=datetime.datetime.now().astimezone().isoformat(timespec='seconds'), pdfium=str(pdfium.PDFIUM_INFO),
                 nota='Generado por scripts/visor/casos_corpus.py; lo leen las pruebas al instalar '
                      '(app/mac/Pruebas/PruebasCorpus.swift). Lleva letras de los PDF del usuario: fuera de git.',
                 documentos=documentos)
    with open(salida, 'w', encoding='utf-8') as f:
        json.dump(datos, f, ensure_ascii=False, separators=(',', ':'))
        f.write('\n')
    print(f'{salida}: {len(documentos)} documentos, {os.path.getsize(salida) // 1024} KB')


if __name__ == '__main__':
    main()
