"""La búsqueda del visor propio en Python (desde la 0.18): lo mismo que app/mac/Visor/Busqueda.swift, regla a regla, para
sacar con el PDFium de la nube lo que tienen que dar las pruebas (casos_motor.py y casos_corpus.py). Si se cambia una regla
allí, se cambia aquí.

Las letras son diccionarios como los de casos_motor.leer_pagina: codigo, generada, guion, holgada (x, y, ancho, alto) y
angulo. Plegar: NFKC, minúsculas (casefold) y sin tildes; Foundation (.caseInsensitive, .diacriticInsensitive,
.widthInsensitive) da lo mismo con el texto latino del corpus [Probable para letras raras: ß, ø, ł].
"""
import math
import unicodedata

# Unicode White_Space: lo mismo que Unicode.Scalar.Properties.isWhitespace en Swift
BLANCOS = {0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000} \
    | set(range(0x2000, 0x200B))
DESCONOCIDA = '�'


def plegar(s):
    s = unicodedata.normalize('NFKC', s).casefold()
    s = ''.join(c for c in unicodedata.normalize('NFD', s) if not unicodedata.combining(c))
    return unicodedata.normalize('NFC', s)


def escalar(codigo):
    """Como Unicode.Scalar(UInt32): None para 0, las mitades de surrogado y lo que pasa de U+10FFFF."""
    if codigo == 0 or 0xD800 <= codigo <= 0xDFFF or codigo > 0x10FFFF:
        return None
    return chr(codigo)


def plegado(letras):
    """(caracteres, letra de cada uno), como Busqueda.plegado."""
    chars, letra = [], []
    for i, l in enumerate(letras):
        if l['guion']:
            continue
        e = escalar(l['codigo'])
        if e is None:
            chars.append(DESCONOCIDA)
            letra.append(i)
            continue
        if l['generada'] or ord(e) in BLANCOS:
            if not chars or chars[-1] != ' ':
                chars.append(' ')
                letra.append(i)
            continue
        if ord(e) < 128:
            chars.append(e.lower() if 'A' <= e <= 'Z' else e)
            letra.append(i)
            continue
        for c in plegar(e):
            chars.append(c)
            letra.append(i)
    return chars, letra


def consulta(texto):
    res = []
    for c in plegar(texto):
        if ord(c) in BLANCOS:
            if res and res[-1] != ' ':
                res.append(' ')
            continue
        res.append(c)
    while res and res[-1] == ' ':
        res.pop()
    return res


def mismo_renglon(a, b, vertical):
    a0, a1 = (a[0], a[0] + a[2]) if vertical else (a[1], a[1] + a[3])
    b0, b1 = (b[0], b[0] + b[2]) if vertical else (b[1], b[1] + b[3])
    solape = min(a1, b1) - max(a0, b0)
    menor = min(a1 - a0, b1 - b0)
    if menor <= 0:
        return solape >= 0
    return solape >= menor / 2


def union(a, b):
    x0, y0 = min(a[0], b[0]), min(a[1], b[1])
    x1, y1 = max(a[0] + a[2], b[0] + b[2]), max(a[1] + a[3], b[1] + b[3])
    return (x0, y0, x1 - x0, y1 - y0)


def cajas(letras, desde, hasta):
    if desde < 0 or hasta >= len(letras) or desde > hasta:
        return []
    res, actual, vertical = [], None, False
    for i in range(desde, hasta + 1):
        l = letras[i]
        if l['generada']:
            if actual is not None:
                res.append(actual)
            actual = None
            continue
        c = l['holgada']
        if c[2] <= 0 and c[3] <= 0:
            continue
        if actual is not None and mismo_renglon(actual, c, vertical):
            actual = union(actual, c)
            continue
        if actual is not None:
            res.append(actual)
        actual = c
        vertical = abs(math.sin(l['angulo'])) > 0.7
    if actual is not None:
        res.append(actual)
    return res


def buscar(texto, letras):
    """[(primera, ultima, cajas)], como Busqueda.buscar (sin la página)."""
    q = consulta(texto)
    if not q:
        return []
    chars, letra = plegado(letras)
    n, m = len(chars), len(q)
    res, i = [], 0
    while i <= n - m:
        j = 0
        while j < m and chars[i + j] == q[j]:
            j += 1
        if j == m:
            primera, ultima = letra[i], letra[i + m - 1]
            res.append((primera, ultima, cajas(letras, primera, ultima)))
            i += m
        else:
            i += 1
    return res
