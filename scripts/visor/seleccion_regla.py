"""La regla de selección del visor propio en Python (desde la 0.40): lo mismo que app/mac/Visor/Seleccion.swift, función a
función, sin PDFium, para comprobarla en la nube con los PDF del corpus (seleccion.py) y sacar casos de prueba. Si se
cambia una regla allí, se cambia aquí.

Las letras son diccionarios como los de casos_motor.leer_pagina (los mismos campos que LetraPDF): codigo, caja y holgada
(x, y, ancho, alto, en espacio PDF), generada, guion y angulo.

- letra_en: la letra que toca un punto con una tolerancia, como FPDFText_GetCharIndexAtPos (CPDF_TextPage::GetIndexAtPos,
  en float32 como PDFium): la primera cuya caja contiene el punto; si ninguna, la de la caja ampliada media tolerancia por
  cada lado con la suma más pequeña de distancias a sus bordes. Comprobada contra PDFium chromium/8193 el 11/12/2026:
  45 900 puntos de 10 PDF del corpus, ninguno distinto.
- letra_cercana: la que no es un blanco con la caja más cerca del punto (la regla del margen).
- letra: la regla v0 entera (VISOR.md §7): letra_en con 5, 10 y 20 puntos y, si no hay ninguna, letra_cercana.
- trozos_pagina y cajas: lo que se pinta de lo seleccionado en una página (decidido el 11/12/2026: partido en los huecos
  grandes, como pdfrx 2.4.5): las letras que no son blancos ni generadas, por renglones, y cada renglón partido donde el
  hueco entre dos letras seguidas pasa de HUECO veces el alto holgado mediano del renglón (HUECO_CON_ESPACIO si entre
  ellas hay un espacio de verdad del PDF, no uno que añadió PDFium); cada trozo es la unión de sus cajas holgadas.
  Los límites salen de los huecos del corpus (VISOR.md §7, 11/12/2026): la prosa justificada llega a 0,84 veces ese alto
  con espacios generados (JIE) y a 2 con espacios de verdad (el escaneado de 1981, a máquina); con 0,65, la regla medida
  al principio en la tabla 6 del KOF, se partían 15 de 118 renglones de prosa del KOF y casi todos los del escaneado.
  pdfrx 2.4.5 no parte: estira el espacio generado como mucho 0,25 veces el alto del renglón (1,5 el de verdad) y deja
  sin pintar el resto del hueco, con lo que en prosa con espacios generados quedan cortes entre casi todas las palabras.
- Desde la 0.41, los trozos se calculan una vez por página (`trozos_pagina`, con renglones enteros: no cambian de forma
  mientras se arrastra; en la 0.40 se calculaban con el tramo, y en 50 de 1440 tramos al azar del corpus salía distinto,
  en fórmulas y en renglones en el límite) y lo seleccionado de una página son sus trozos dentro del tramo, recortados
  (`seleccion_pagina`); `cajas`, lo mismo sin la regla de columnas (para las pruebas).
- Regla de columnas (0.41; decisión 6 de F3, acordada el 11/12/2026 a las 15:41): la franja es lo que va, a lo ancho del
  renglón, del trozo entero donde empieza lo seleccionado al trozo entero donde acaba (`franja`), solo dentro de una página
  (pasar a otra es cruzar el hueco grande que hay entre las dos: el orden del texto). En una página donde algún renglón
  tiene trozos dentro y fuera de esa franja (partes lado a lado: una tabla, columnas guardadas fila a fila), solo quedan
  los trozos que la tocan: arrastrar hacia abajo dentro de una columna coge esa columna; de una columna a otra, las de en
  medio; de punta a punta, filas enteras. Si no hay ningún renglón así (prosa, o columnas guardadas una detrás de otra),
  todo, como la regla v0.
"""
import math

# Unicode White_Space: lo mismo que Unicode.Scalar.Properties.isWhitespace en Swift (como en busqueda.py)
BLANCOS = {0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x20, 0x85, 0xA0, 0x1680, 0x2028, 0x2029, 0x202F, 0x205F, 0x3000} \
    | set(range(0x2000, 0x200B))
TOLERANCIAS = (5.0, 10.0, 20.0)   # puntos
HUECO = 1.0                       # veces el alto holgado mediano del renglón
HUECO_CON_ESPACIO = 3.0           # lo mismo si en el hueco hay un espacio de verdad (no generado)


def _f32(x):
    """Un número como float de 32 bits (lo que usa PDFium para cajas y puntos)."""
    import struct
    return struct.unpack('f', struct.pack('f', x))[0]


def es_blanco(l):
    return l['codigo'] in BLANCOS


def letra_en(letras, x, y, tolerancia):
    """Como FPDFText_GetCharIndexAtPos(x, y, tolerancia, tolerancia); None si no hay ninguna."""
    px, py = _f32(x), _f32(y)
    h = _f32(_f32(tolerancia) / 2)
    cerca, mejor = None, 10000.0
    for i, l in enumerate(letras):
        cx, cy, an, al = l['caja']
        iz, ab, de, ar = _f32(cx), _f32(cy), _f32(cx + an), _f32(cy + al)
        if de >= px >= iz and ar >= py >= ab:
            return i
        if tolerancia <= 0:
            continue
        if not (_f32(de + h) >= px >= _f32(iz - h) and _f32(ar + h) >= py >= _f32(ab - h)):
            continue
        d = _f32(min(abs(_f32(px - iz)), abs(_f32(px - de)))) + _f32(min(abs(_f32(py - ab)), abs(_f32(py - ar))))
        if d < mejor:
            mejor, cerca = d, i
    return cerca


def letra_cercana(letras, x, y):
    """(índice, distancia) de la letra que no es un blanco con la caja más cerca; None si no hay ninguna."""
    mejor = None
    for i, l in enumerate(letras):
        if es_blanco(l):
            continue
        cx, cy, an, al = l['caja']
        d = math.hypot(max(cx - x, 0, x - (cx + an)), max(cy - y, 0, y - (cy + al)))
        if mejor is None or d < mejor[1]:
            mejor = (i, d)
    return mejor


def letra(letras, x, y):
    """(índice, cómo) con la regla v0; None en una página sin letras que no sean blancos."""
    for t in TOLERANCIAS:
        i = letra_en(letras, x, y, t)
        if i is not None:
            return i, 'debajo' if t == TOLERANCIAS[0] else f'a menos de {t:g} pt'
    c = letra_cercana(letras, x, y)
    if c is None:
        return None
    return c[0], f'la más cercana, a {c[1]:.0f} pt'


def mismo_renglon(a, b, vertical):
    """Como Busqueda.mismoRenglon: en el alto del renglón (el ancho, si va girado) se solapan la mitad de la menor."""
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


def mediana(v):
    s = sorted(v)
    n = len(s)
    if n == 0:
        return 0.0
    return s[n // 2] if n % 2 else (s[n // 2 - 1] + s[n // 2]) / 2


def renglones(letras, desde, hasta):
    """[(índices, vertical)]: las letras que se pintan (ni blancos ni generadas, con caja holgada), por renglones."""
    res, actual, union_actual, vertical = [], None, None, False
    for i in range(max(0, desde), min(len(letras) - 1, hasta) + 1):
        l = letras[i]
        if l['generada'] or es_blanco(l):
            continue
        c = l['holgada']
        if c[2] <= 0 and c[3] <= 0:
            continue
        if actual is not None and mismo_renglon(union_actual, c, vertical):
            actual.append(i)
            union_actual = union(union_actual, c)
            continue
        if actual is not None:
            res.append((actual, vertical))
        actual, union_actual = [i], c
        vertical = abs(math.sin(l['angulo'])) > 0.7
    if actual is not None:
        res.append((actual, vertical))
    return res


def con_espacio(letras, a, b):
    """Si entre las letras a y b (sin contarlas) hay un blanco de verdad del PDF (no uno que añadió PDFium)."""
    return any(es_blanco(letras[i]) and not letras[i]['generada'] for i in range(a + 1, b))


# --- 0.41: trozos por página y regla de columnas -------------------------------------------------------------------


def trozos_pagina(letras):
    """Los trozos de toda la página, en el orden del texto (Seleccion.trozos): dicts con renglon, primera y ultima (índices
    de su primera y su última letra pintada), caja (la unión de sus cajas holgadas) y vertical."""
    res = []
    for n, (indices, vertical) in enumerate(renglones(letras, 0, len(letras) - 1)):
        alto = mediana([letras[i]['holgada'][2] if vertical else letras[i]['holgada'][3] for i in indices])
        trozo, primera, ultima, a_min, a_max, anterior = None, -1, -1, 0.0, 0.0, -1
        for i in indices:
            l = letras[i]
            c = l['caja'] if (l['caja'][2] > 0 or l['caja'][3] > 0) else l['holgada']
            a0, a1 = (c[1], c[1] + c[3]) if vertical else (c[0], c[0] + c[2])
            if trozo is not None:
                limite = (HUECO_CON_ESPACIO if con_espacio(letras, anterior, i) else HUECO) * alto
                if max(0.0, a0 - a_max, a_min - a1) > limite:
                    res.append(dict(renglon=n, primera=primera, ultima=ultima, caja=trozo, vertical=vertical))
                    trozo = None
            if trozo is None:
                trozo, primera, a_min, a_max = l['holgada'], i, a0, a1
            else:
                trozo, a_min, a_max = union(trozo, l['holgada']), min(a_min, a0), max(a_max, a1)
            ultima = anterior = i
        if trozo is not None:
            res.append(dict(renglon=n, primera=primera, ultima=ultima, caja=trozo, vertical=vertical))
    return res


def _pintadas(letras, a, b):
    """La unión de las cajas holgadas de las letras pintadas de a a b; None si ninguna"""
    caja = None
    for i in range(max(0, a), min(len(letras) - 1, b) + 1):
        l = letras[i]
        if l['generada'] or es_blanco(l):
            continue
        h = l['holgada']
        if h[2] <= 0 and h[3] <= 0:
            continue
        caja = h if caja is None else union(caja, h)
    return caja


def trozo_de(trozos, i, hacia):
    """El trozo de la letra i: el que la contiene; si es un blanco o una generada (entre dos trozos), el siguiente en el
    orden del texto (hacia=+1, donde empieza lo seleccionado) o el anterior (hacia=-1, donde acaba); None sin trozos"""
    for t in trozos:
        if t['primera'] <= i <= t['ultima']:
            return t
    if hacia > 0:
        for t in trozos:
            if t['primera'] > i:
                return t
        return trozos[-1] if trozos else None
    for t in reversed(trozos):
        if t['ultima'] < i:
            return t
    return trozos[0] if trozos else None


def _eje(t, vertical):
    c = t['caja']
    return (c[1], c[1] + c[3]) if vertical else (c[0], c[0] + c[2])


def franja_de(trozos, desde, hasta):
    """La franja de lo seleccionado en una página, de la letra desde a la letra hasta (en el orden del texto; Seleccion.franja
    con una SeleccionTexto de una sola página)"""
    return franja(trozo_de(trozos, desde, +1), trozo_de(trozos, hasta, -1))


def cajas(letras, desde, hasta):
    """Lo que se pinta de las letras de desde a hasta (las dos dentro; se recorta a las de la página) sin la regla de
    columnas, en espacio PDF: (x, y, ancho, alto), un recuadro por trozo (Seleccion.cajas)"""
    lo, hi = max(0, desde), min(len(letras) - 1, hasta)
    if lo > hi:
        return []
    return [c for (_, _, _, c) in seleccion_pagina(letras, trozos_pagina(letras), lo, hi, None)[0]]


def franja(trozo_desde, trozo_hasta):
    """La franja de columnas: (inicio, fin, vertical), a lo ancho del renglón, de un trozo al otro; None si faltan o si
    uno va girado y el otro no"""
    if trozo_desde is None or trozo_hasta is None or trozo_desde['vertical'] != trozo_hasta['vertical']:
        return None
    v = trozo_desde['vertical']
    a, b = _eje(trozo_desde, v), _eje(trozo_hasta, v)
    return (min(a[0], b[0]), max(a[1], b[1]), v)


def _toca(t, f):
    if t['vertical'] != f[2]:
        return True     # otro sentido: no se puede comparar, se queda
    a0, a1 = _eje(t, f[2])
    return a1 >= f[0] and a0 <= f[1]


def seleccion_pagina(letras, trozos, lo, hi, franja_=None):
    """Lo seleccionado de una página: ([(trozo, a, b, caja)], fuera). Los trozos que tocan el tramo [lo, hi], recortados
    (a y b: sus letras primera y última dentro del tramo; caja: lo que se pinta). Con una franja y alguna parte lado a lado
    en la página (un renglón con trozos dentro y fuera de ella), solo los que la tocan; `fuera`, los que se quitan."""
    dentro = [t for t in trozos if t['ultima'] >= lo and t['primera'] <= hi]
    fuera = []
    if franja_ is not None:
        por_renglon = {}
        for t in dentro:
            por_renglon.setdefault(t['renglon'], []).append(_toca(t, franja_))
        if any(True in v and False in v for v in por_renglon.values()):
            fuera = [t for t in dentro if not _toca(t, franja_)]
            dentro = [t for t in dentro if _toca(t, franja_)]
    res = []
    for t in dentro:
        a, b = max(t['primera'], lo), min(t['ultima'], hi)
        caja = _pintadas(letras, a, b)
        if caja is not None:
            res.append((t, a, b, caja))
    return res, fuera


def seleccionadas(lo, hi, fuera):
    """Las letras seleccionadas de una página: las del tramo [lo, hi] menos las de los trozos que se quitan (los blancos y
    las generadas de entre medias se quedan: así el texto es el de PDFium cuando no se quita nada)"""
    quitar = set()
    for t in fuera:
        quitar.update(range(t['primera'], t['ultima'] + 1))
    return [i for i in range(lo, hi + 1) if i not in quitar]
