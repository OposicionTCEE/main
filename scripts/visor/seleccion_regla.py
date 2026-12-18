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
- Copiar (0.44; aprobado el 14/12/2026 a las 22:35, VISOR.md §7, «Copiar (0.44)»): `copiar` junta los renglones de un
  párrafo con un espacio y une sin guion la palabra partida a final de renglón (el guion de PDFium; se queda si detrás va
  una mayúscula o una cifra), salvo los saltos de `salto` (tablas y fórmulas, girados, cambio de alto, hueco, otro sitio,
  renglón corto) y las listas (`empieza_lista`); entre páginas, salto. Lo mismo que Copiar.swift, función a función.
- Cabeceras, pies y números de página (0.45; decisión 5 de F3, la C, y las reglas aprobadas el 14/12/2026 a las 23:06): al
  pasar de una página a otra, fuera los renglones de las franjas de arriba y abajo (`FRANJA`) que se repiten en una página
  a 1 o 2 de distancia, con las cifras como # y a la misma altura (`franjas`, `repetidos`), salvo los rótulos de figuras y
  tablas (`es_rotulo`), y las letras que el PDF marca como artefacto; se quedan los renglones donde empieza o acaba la
  selección (`quitar`); y el párrafo que sigue en la página siguiente, junto (`salto_entre_paginas`). Desde la 0.45.1
  (aprobada el 15/12/2026 a las 00:01), más tolerante con los escaneados: sin blancos ni signos al comparar (`clave`),
  también lo parecido (`parecido`, con el alto ± 20 %), con la altura ± el mayor de 1 alto y el 2,5 % de la página
  (`tolerancia`), y los renglones justo debajo de un rótulo, del rótulo (`del_rotulo`).
- Notas al pie (0.45.2; aprobada el 18/12/2026 a las 14:16): al copiar, las notas de cada página (`notas_pagina`: abajo,
  con letra más pequeña que el texto, sin texto debajo en su columna y desde el primer renglón con llamada,
  `empieza_llamada`) van al final de lo copiado, tras un renglón en blanco, cada una en su renglón y con un espacio tras
  su llamada si va pegada (`copiar_con_notas`, `copiar(…, notas=True)`, `separar_llamada`); si lo seleccionado empieza en
  una nota, nada se mueve.
- Doble y triple clic (0.46; aprobada el 18/12/2026 a las 16:46): la palabra (`palabra`) o el párrafo con las reglas de
  copiar (`parrafo`; en una tabla, el trozo de la celda), y al arrastrar, palabra a palabra o párrafo a párrafo
  (`extremos`), como Clics.swift.
- Regla de columnas (0.41; decisión 6 de F3, acordada el 11/12/2026 a las 15:41): la franja es lo que va, a lo ancho del
  renglón, del trozo entero donde empieza lo seleccionado al trozo entero donde acaba (`franja`), solo dentro de una página
  (pasar a otra es cruzar el hueco grande que hay entre las dos: el orden del texto). En una página donde algún renglón
  tiene trozos dentro y fuera de esa franja (partes lado a lado: una tabla, columnas guardadas fila a fila), solo quedan
  los trozos que la tocan: arrastrar hacia abajo dentro de una columna coge esa columna; de una columna a otra, las de en
  medio; de punta a punta, filas enteras. Si no hay ningún renglón así (prosa, o columnas guardadas una detrás de otra),
  todo, como la regla v0.
"""
import collections
import math
import unicodedata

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


def seleccion_pagina(letras, trozos, lo, hi, franja_=None, quitar=frozenset()):
    """Lo seleccionado de una página: ([(trozo, a, b, caja)], fuera). Los trozos que tocan el tramo [lo, hi], recortados
    (a y b: sus letras primera y última dentro del tramo; caja: lo que se pinta). Con una franja y alguna parte lado a lado
    en la página (un renglón con trozos dentro y fuera de ella), solo los que la tocan; `fuera`, los que se quitan. Desde la
    0.45, sin los trozos cuyas letras están todas en `quitar` (cabeceras y pies al pasar de una página a otra)."""
    dentro = [t for t in trozos if t['ultima'] >= lo and t['primera'] <= hi]
    if quitar:
        dentro = [t for t in dentro if not all(i in quitar for i in range(t['primera'], t['ultima'] + 1))]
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


# --- 0.44: copiar --------------------------------------------------------------------------------------------------------

HUECO_PARRAFO = 0.8   # altos de hueco entre dos renglones a partir de los que empieza otro párrafo
CORTO = 2.0           # altos que le faltan a un renglón hasta el borde de su columna para que ahí acabe el párrafo
TAMANO = 0.2          # cambio del alto (título, nota al pie): otro bloque
LIGADURAS = {0xFB00: 'ff', 0xFB01: 'fi', 0xFB02: 'fl', 0xFB03: 'ffi', 0xFB04: 'ffl', 0xFB05: 'st', 0xFB06: 'st'}
VINETAS = set('•‣◦▪▫●○■□►✓✔*·–—-')
ROMANOS = set('ivxlc')


def renglones_copia(letras, trozos):
    """Los renglones de una página para copiar (Copiar.renglones): sus trozos, la unión de sus cajas, el alto mediano de sus
    letras que se pintan (el ancho si va girado), sus letras primera y última, si va girado y el borde de su columna (de
    los renglones de un trozo que se solapan con él a lo ancho, el borde derecho que deja a su izquierda el 90 %)."""
    res, i = [], 0
    while i < len(trozos):
        j = i
        while j + 1 < len(trozos) and trozos[j + 1]['renglon'] == trozos[i]['renglon']:
            j += 1
        ts = trozos[i:j + 1]
        caja = ts[0]['caja']
        for t in ts[1:]:
            caja = union(caja, t['caja'])
        vertical = ts[0]['vertical']
        altos = []
        for t in ts:
            for k in range(t['primera'], t['ultima'] + 1):
                l = letras[k]
                if l['generada'] or es_blanco(l) or l['holgada'][3] <= 0:
                    continue
                altos.append(l['holgada'][2] if vertical else l['holgada'][3])
        res.append(dict(trozos=ts, caja=caja, alto=mediana(altos), primera=ts[0]['primera'], ultima=ts[-1]['ultima'],
                        vertical=vertical, borde=caja[0] + caja[2]))
        i = j + 1
    unos = [r for r in res if len(r['trozos']) == 1 and not r['vertical']]
    for r in res:
        c = r['caja']
        der = sorted(o['caja'][0] + o['caja'][2] for o in unos
                     if min(o['caja'][0] + o['caja'][2], c[0] + c[2]) - max(o['caja'][0], c[0]) > 0)
        if der:
            r['borde'] = der[len(der) * 9 // 10]
    return res


def _sin_texto(cod):
    return cod == 0 or 0xD800 <= cod <= 0xDFFF or cod > 0x10FFFF


def texto_renglon(letras, r, dentro, cuentas):
    """(texto, guion): las letras del renglón que están dentro, con los blancos y las generadas juntados en un espacio (ni
    al principio ni al final), las ligaduras en letras y sin guiones blandos ni letras sin texto. Si acaba en el guion de
    PDFium, va fuera del texto y `guion` es True (lo decide quien junta)."""
    s, espacio, guion = [], False, False
    for k in range(r['primera'], r['ultima'] + 1):
        if not dentro(k):
            continue
        l = letras[k]
        cod = l['codigo']
        if l['guion']:
            trozo = '-'
        elif l['generada'] or es_blanco(l):
            espacio = True
            continue
        elif _sin_texto(cod):
            cuentas['sin texto'] += 1
            continue
        elif cod == 0xAD:
            cuentas['guiones blandos'] += 1
            continue
        elif cod in LIGADURAS:
            trozo = LIGADURAS[cod]
            cuentas['ligaduras'] += 1
        else:
            trozo = chr(cod)
        if espacio and s:
            s.append(' ')
        espacio = False
        s.append(trozo)
        guion = bool(l['guion'])
    if guion:
        s.pop()
        if s and s[-1] == ' ':
            s.pop()
    return ''.join(s), guion


def salto(a, b):
    """Por qué no se junta el renglón a con el siguiente, b (Copiar.salto); None: se juntan."""
    if len(a['trozos']) > 1 or len(b['trozos']) > 1:
        return 'tabla'
    if a['vertical'] or b['vertical']:
        return 'girado'
    alto = max(a['alto'], b['alto'])
    if alto <= 0:
        alto = 1.0
    if abs(a['alto'] - b['alto']) / alto > TAMANO:
        return 'tamaño'
    ca, cb = a['caja'], b['caja']
    if min(ca[0] + ca[2], cb[0] + cb[2]) - max(ca[0], cb[0]) > 0:
        hueco = (ca[1] - (cb[1] + cb[3])) / alto
        if hueco > HUECO_PARRAFO:
            return 'hueco'
        if hueco < -0.5:
            return 'arriba'
    elif cb[1] + cb[3] < ca[1] - 0.5 * alto:
        return 'otro sitio'
    if (a['borde'] - (ca[0] + ca[2])) / alto > CORTO:
        return 'corto'
    return None


def empieza_lista(t):
    """Si un renglón empieza con viñeta y espacio, o con 1 o 2 cifras, una letra o de 1 a 5 números romanos en minúscula,
    entre paréntesis o no, seguidos de punto o paréntesis y espacio (Copiar.empiezaLista)."""
    if len(t) >= 2 and t[0] in VINETAS and t[1] == ' ':
        return True
    i = 1 if t[:1] == '(' else 0

    def cierra(j):
        return t[j:j + 1] in ('.', ')') and t[j + 1:j + 2] == ' '

    j = i
    while j < len(t) and j - i < 3 and '0' <= t[j] <= '9':
        j += 1
    if j > i:
        return j - i <= 2 and cierra(j)
    if i < len(t) and t[i].isascii() and t[i].isalpha() and cierra(i + 1):
        return True
    j = i
    while j < len(t) and j - i < 6 and t[j] in ROMANOS:
        j += 1
    return 1 <= j - i <= 5 and cierra(j)


def mayuscula_o_cifra(t):
    return bool(t) and unicodedata.category(t[0]) in ('Lu', 'Nd')


def salto_entre_paginas(a, b):
    """0.45: por qué no se junta el último renglón de una página, a, con el primero de la siguiente, b (Copiar.saltoEntrePaginas):
    como `salto`, sin lo que compara sitios de dos páginas (hueco, arriba, otro sitio); None: se juntan."""
    if len(a['trozos']) > 1 or len(b['trozos']) > 1:
        return 'tabla'
    if a['vertical'] or b['vertical']:
        return 'girado'
    alto = max(a['alto'], b['alto'])
    if alto <= 0:
        alto = 1.0
    if abs(a['alto'] - b['alto']) / alto > TAMANO:
        return 'tamaño'
    if (a['borde'] - (a['caja'][0] + a['caja'][2])) / alto > CORTO:
        return 'corto'
    return None


def copiar(paginas, notas=False):
    """(texto, cuentas): lo copiado de varias páginas en orden, cada una (letras, trozos, dentro), con dentro(k) True si la
    letra k está seleccionada (seleccionadas). Desde la 0.45, el último renglón de una página y el primero de la siguiente
    se juntan como los de una misma página, sin lo que compara sitios (`salto_entre_paginas`). Desde la 0.45.2, con
    `notas`, lo copiado son notas al pie: cada renglón con llamada empieza otro renglón y se separa la llamada pegada."""
    cuentas = collections.Counter()
    salida, pendiente, hay, ultimo = [], False, False, None
    for letras, trozos, dentro in paginas:
        anterior, en_pagina = None, False
        for r in renglones_copia(letras, trozos):
            t, guion = texto_renglon(letras, r, dentro, cuentas)
            if not t and not guion:
                continue
            llamada = notas and empieza_llamada(t)
            if llamada:
                t = separar_llamada(t)
            cuentas['renglones'] += 1
            en_pagina = True
            if hay:
                if anterior is None:
                    motivo = salto_entre_paginas(ultimo, r) or ('lista' if empieza_lista(t) else None)
                else:
                    motivo = salto(anterior, r) or ('lista' if empieza_lista(t) else None)
                if not motivo and llamada:
                    motivo = 'nota'
                if motivo:
                    cuentas['salto ' + motivo] += 1
                    if pendiente:
                        salida.append('-')
                    salida.append('\n')
                elif pendiente:
                    if mayuscula_o_cifra(t):
                        salida.append('-')
                        cuentas['guiones dejados'] += 1
                    else:
                        cuentas['guiones quitados'] += 1
                    cuentas['juntados'] += 1
                else:
                    salida.append(' ')
                    cuentas['juntados'] += 1
            salida.append(t)
            pendiente, hay, anterior, ultimo = guion, True, r, r
        if en_pagina:
            cuentas['páginas'] += 1
    if pendiente:
        salida.append('-')
    return ''.join(salida), cuentas


# --- 0.45: cabeceras, pies y números de página al pasar de una página a otra --------------------------------------------

FRANJA = 0.10         # de la página: la franja de arriba y la de abajo
VECINAS = 2           # páginas antes y después en las que buscar el mismo renglón
ALTURA = 1.0          # altos de diferencia de altura con el de la vecina…
ALTURA_PAGINA = 0.025  # …o, si es más, esta parte del alto de la página (0.45.1: el escaneo mueve la cabecera)
PARECIDO = 0.8        # 0.45.1: lo que tienen que parecerse dos claves que no son iguales (`parecido`)
ROTULOS = ('gráfico', 'grafico', 'cuadro', 'recuadro', 'tabla', 'table', 'figura', 'figure', 'fig.', 'chart', 'esquema',
           'mapa', 'ilustración', 'ilustracion', 'exhibit', 'box')


def mascara(t):
    """El texto de un renglón para compararlo: cada grupo de cifras seguidas, un #; en minúsculas; los blancos, juntos."""
    s, cifra = [], False
    for ch in t:
        if unicodedata.category(ch) == 'Nd':
            if not cifra:
                s.append('#')
            cifra = True
        else:
            s.append(ch)
            cifra = False
    return ' '.join(''.join(s).lower().split())


def es_rotulo(t):
    """Si un renglón empieza por el nombre de una figura o una tabla (Gráfico, Cuadro, Table, Fig.…), sin más letras ni
    cifras pegadas: esos no son cabeceras, aunque se repitan arriba de varias páginas."""
    t = t.lower()
    for w in ROTULOS:
        if t.startswith(w):
            sigue = t[len(w):len(w) + 1]
            if not sigue or not sigue.isalnum():
                return True
    return False


def clave(m):
    """0.45.1: la máscara de un renglón para compararlo: solo sus letras y los #, sin blancos ni signos (el OCR de un
    escaneo parte las palabras distinto en cada página: «eco nom ics», «econom ics»)"""
    return ''.join(ch for ch in m if ch == '#' or unicodedata.category(ch)[0] == 'L')


def parecido(a, b):
    """0.45.1: cuánto se parecen dos claves: las letras que casan en orden (la subsecuencia común más larga) entre las de la
    más larga, como Lin (HP, 2002); 1 si son iguales, 0 si una está vacía"""
    if a == b:
        return 1.0
    if not a or not b:
        return 0.0
    previa = [0] * (len(b) + 1)
    for ca in a:
        fila = [0] * (len(b) + 1)
        for j, cb in enumerate(b):
            fila[j + 1] = previa[j] + 1 if ca == cb else max(previa[j + 1], fila[j])
        previa = fila
    return previa[-1] / max(len(a), len(b))


def del_rotulo(a, b):
    """0.45.1: si el renglón b, el siguiente con texto tras a, es del mismo bloque: debajo (hueco de −0,5 a HUECO_PARRAFO
    altos), solapados a lo ancho y con el alto ± TAMANO (el título de un recuadro, en varios renglones bajo su rótulo)"""
    if a['vertical'] or b['vertical']:
        return False
    alto = max(a['alto'], b['alto'])
    if alto <= 0:
        alto = 1.0
    ca, cb = a['caja'], b['caja']
    if min(ca[0] + ca[2], cb[0] + cb[2]) - max(ca[0], cb[0]) <= 0:
        return False
    hueco = (ca[1] - (cb[1] + cb[3])) / alto
    return -0.5 <= hueco <= HUECO_PARRAFO and abs(a['alto'] - b['alto']) / alto <= TAMANO


def franjas(letras, renglones, caja, giro=0):
    """Los renglones de las franjas de arriba y de abajo de una página, sin los rótulos: dicts con arriba, mascara, clave,
    y (abajo del renglón, desde abajo de la página), alto, tolerancia (lo que puede cambiar su altura en otra página),
    primera y ultima. caja: (x, y, ancho, alto) de la página en el espacio PDF. Las páginas giradas y los renglones
    girados no cuentan. Desde la 0.45.1, los renglones justo debajo de un rótulo (`del_rotulo`) son del rótulo."""
    if giro:
        return []
    x, y, an, al = caja
    res, previo = [], None      # previo: el renglón anterior con texto y si es rótulo (o de su bloque)
    for r in renglones:
        t, g = texto_renglon(letras, r, lambda i: True, collections.Counter())
        t = t + ('-' if g else '')
        if not t:
            continue
        rotulo = es_rotulo(t) or (previo is not None and previo[1] and del_rotulo(previo[0], r))
        previo = (r, rotulo)
        if r['vertical'] or rotulo:
            continue
        c = r['caja']
        if c[1] >= y + al - FRANJA * al:
            arriba = True
        elif c[1] + c[3] <= y + FRANJA * al:
            arriba = False
        else:
            continue
        alto = r['alto'] if r['alto'] > 0 else 1.0
        m = mascara(t)
        res.append(dict(arriba=arriba, mascara=m, clave=clave(m), y=c[1] - y, alto=alto,
                        tolerancia=max(ALTURA * alto, ALTURA_PAGINA * al), primera=r['primera'], ultima=r['ultima']))
    return res


def iguales(a, b):
    """0.45.1: si dos renglones de franja dicen lo mismo: la misma clave, o claves parecidas (≥ PARECIDO) con el alto
    ± TAMANO"""
    if a['clave'] == b['clave']:
        return True
    return abs(a['alto'] - b['alto']) / max(a['alto'], b['alto']) <= TAMANO and parecido(a['clave'], b['clave']) >= PARECIDO


def repetidos(propia, vecinas):
    """Los renglones de las franjas de una página que salen en alguna vecina: en la misma franja, a la misma altura (± su
    tolerancia) y diciendo lo mismo (`iguales`): [(primera, ultima)]."""
    res = []
    for l in propia:
        if any(o['arriba'] == l['arriba'] and abs(o['y'] - l['y']) <= l['tolerancia'] and iguales(l, o)
               for v in vecinas for o in v):
            res.append((l['primera'], l['ultima']))
    return res


def tramos(indices):
    """Índices seguidos, en tramos [(primero, último)]."""
    res = []
    for i in sorted(indices):
        if res and i == res[-1][1] + 1:
            res[-1] = (res[-1][0], i)
        else:
            res.append((i, i))
    return res


def de_la_pagina(k, paginas, datos, artefactos, memo=None):
    """Lo que se quita de la página k al copiar de una página a otra, en tramos [(primera, ultima)]: sus renglones
    repetidos en las franjas y sus artefactos. datos(p) -> (letras, trozos, caja, giro) o None; artefactos(p) -> índices;
    memo: las franjas ya hechas de cada página."""
    memo = {} if memo is None else memo

    def fr(p):
        if p not in memo:
            d = datos(p)
            memo[p] = franjas(d[0], renglones_copia(d[0], d[1]), d[2], d[3]) if d else []
        return memo[p]

    vecinas = [fr(p) for p in range(k - VECINAS, k + VECINAS + 1) if p != k and 1 <= p <= paginas]
    return repetidos(fr(k), vecinas) + tramos(artefactos(k))


def quitar(rangos, k, desde, hasta):
    """Las letras que se quitan de la página k de una selección de desde a hasta ((página, índice)): las de los tramos,
    salvo los tramos donde empieza o acaba la selección; ninguna si no pasa de una página a otra."""
    if desde[0] == hasta[0]:
        return set()
    res = set()
    for a, b in rangos:
        if (k == desde[0] and a <= desde[1] <= b) or (k == hasta[0] and a <= hasta[1] <= b):
            continue
        res.update(range(a, b + 1))
    return res


# --- 0.45.2: notas al pie al final de lo copiado ---------------------------------------------------------------------------

NOTA_MENOR = 0.9      # del alto del texto: más pequeño que esto, puede ser nota
LLAMADAS = set('*†‡§¶⁰¹²³⁴⁵⁶⁷⁸⁹')


def _llamada(t):
    """Cuántos caracteres de llamada hay al principio de t: los de LLAMADAS seguidos o de 1 a 3 cifras (0 si no hay)"""
    i = 0
    if t and t[0] in LLAMADAS:
        while i < len(t) and t[i] in LLAMADAS:
            i += 1
        return i
    while i < len(t) and '0' <= t[i] <= '9':
        i += 1
    return i if 1 <= i <= 3 else 0


def empieza_llamada(t):
    """Si un renglón empieza con la llamada de una nota: *, †, ‡, §, ¶ o cifras voladas, o de 1 a 3 cifras, y detrás,
    con o sin espacio, una letra («1 For…», «3El…», «*Aquesta…»; no «1−α», «0 075», «2007», ni un número solo)"""
    t = t.lstrip()
    i = _llamada(t)
    if not i:
        return False
    while i < len(t) and t[i] == ' ':
        i += 1
    return i < len(t) and unicodedata.category(t[i])[0] == 'L'


def separar_llamada(t):
    """Con un espacio entre la llamada y el texto de la nota si van pegados («3El» → «3 El»)"""
    i = _llamada(t)
    if 0 < i < len(t) and unicodedata.category(t[i])[0] == 'L':
        return t[:i] + ' ' + t[i:]
    return t


def alto_texto(renglones):
    """El alto del texto de una página: el alto de renglón (en décimas) con más letras; el primero si empatan; None si no
    hay ninguno"""
    peso, orden = {}, []
    for r in renglones:
        if r['alto'] > 0:
            k = math.floor(r['alto'] * 10 + 0.5)
            if k not in peso:
                peso[k] = 0
                orden.append(k)
            peso[k] += r['ultima'] - r['primera'] + 1
    if not orden:
        return None
    mejor = orden[0]
    for k in orden[1:]:
        if peso[k] > peso[mejor]:
            mejor = k
    return mejor / 10


def _solapan(a, b):
    return min(a['caja'][0] + a['caja'][2], b['caja'][0] + b['caja'][2]) - max(a['caja'][0], b['caja'][0]) > 0


def notas_pagina(letras, trozos, fuera=frozenset()):
    """Las letras de las notas al pie de una página (un conjunto de índices), sin contar las de `fuera` (cabeceras, pies,
    números de página y artefactos, de_la_pagina): de los renglones de menos de NOTA_MENOR del alto del texto sin ningún
    renglón del alto del texto debajo que se solape a lo ancho (la zona de notas, por columnas), y sin los rótulos de
    figuras y tablas ni su bloque, los bloques (renglones solapados a lo ancho, con huecos de hasta HUECO_PARRAFO altos)
    en los que algún renglón empieza con llamada: así entra también lo que sigue de una nota de la página anterior"""
    rs = [r for r in renglones_copia(letras, trozos) if not all(i in fuera for i in range(r['primera'], r['ultima'] + 1))]
    cuerpo = alto_texto(rs)
    if cuerpo is None:
        return set()
    textos = {}

    def texto(r):
        if r['primera'] not in textos:
            textos[r['primera']] = texto_renglon(letras, r, lambda i: i not in fuera, collections.Counter())[0]
        return textos[r['primera']]

    pequenos = [r for r in rs if 0 < r['alto'] < NOTA_MENOR * cuerpo and not r['vertical'] and texto(r)]
    grandes = [r for r in rs if r['alto'] >= NOTA_MENOR * cuerpo and texto(r)]
    zona = [r for r in pequenos
            if not any(g['caja'][1] + g['caja'][3] <= r['caja'][1] + 0.01 and _solapan(g, r) for g in grandes)]
    # de arriba abajo (a la misma altura, por su primera letra), sin los rótulos ni su bloque (un renglón con llamada empieza
    # nota, aunque vaya justo debajo de un rótulo)
    zona.sort(key=lambda r: (-r['caja'][1], r['primera']))
    limpia, previo = [], None
    for r in zona:
        rotulo = es_rotulo(texto(r)) or (not empieza_llamada(texto(r)) and previo is not None and previo[1]
                                         and del_rotulo(previo[0], r))
        previo = (r, rotulo)
        if not rotulo:
            limpia.append(r)
    padre = list(range(len(limpia)))

    def raiz(i):
        while padre[i] != i:
            padre[i] = padre[padre[i]]
            i = padre[i]
        return i

    def juntos(a, b):
        if not _solapan(a, b):
            return False
        alto = max(a['alto'], b['alto'])
        hueco = max(a['caja'][1] - (b['caja'][1] + b['caja'][3]), b['caja'][1] - (a['caja'][1] + a['caja'][3]))
        return hueco / alto <= HUECO_PARRAFO

    for i in range(len(limpia)):
        for j in range(i + 1, len(limpia)):
            if juntos(limpia[i], limpia[j]):
                x, y = raiz(i), raiz(j)
                padre[x] = y
    con_llamada = {raiz(i) for i, r in enumerate(limpia) if empieza_llamada(texto(r))}
    res = set()
    for i, r in enumerate(limpia):
        if raiz(i) in con_llamada:
            res.update(range(r['primera'], r['ultima'] + 1))
    return res


def copiar_con_notas(paginas, mover=True):
    """(texto, cuentas): lo copiado de varias páginas, cada una (letras, trozos, dentro, notas), con las notas al final:
    primero lo demás (copiar), luego un renglón en blanco y las notas (copiar con notas=True). Sin `mover` (lo seleccionado
    empieza en una nota) o sin notas dentro, como copiar."""
    sin = [(l, t, d) for l, t, d, n in paginas]
    if not mover or not any(n for l, t, d, n in paginas):
        return copiar(sin)
    cuerpo = copiar([(l, t, (lambda i, d=d, n=n: d(i) and i not in n)) for l, t, d, n in paginas])
    nota = copiar([(l, t, (lambda i, d=d, n=n: d(i) and i in n)) for l, t, d, n in paginas], notas=True)
    if not nota[0]:
        return cuerpo
    cuentas = cuerpo[1] + nota[1]
    cuentas['páginas'] = cuerpo[1]['páginas'] or nota[1]['páginas']
    cuentas['notas'] = nota[1]['renglones']
    return (cuerpo[0] + '\n\n' + nota[0] if cuerpo[0] else nota[0]), cuentas


# --- 0.46: doble y triple clic ---------------------------------------------------------------------------------------

APOSTROFOS = {0x27, 0x2019, 0x2BC}


def _de_palabra(letras, k):
    """Si la letra k es de palabra: letra, marca o cifra (Unicode L, M o N) y no generada"""
    l = letras[k]
    if l['generada'] or l['guion']:
        return False
    c = l['codigo']
    if c <= 0 or c > 0x10FFFF or 0xD800 <= c <= 0xDFFF:
        return False
    return unicodedata.category(chr(c))[0] in 'LMN'


def _cifra(letras, k):
    c = letras[k]['codigo']
    return (not letras[k]['generada'] and 0 < c <= 0x10FFFF and not 0xD800 <= c <= 0xDFFF
            and unicodedata.category(chr(c)) == 'Nd')


def _une(letras, k):
    """Si la letra k une dos partes de una palabra: un apóstrofo entre letras de palabra, o un punto o una coma entre dos
    cifras («1.000», «2,5»)"""
    if k <= 0 or k >= len(letras) - 1 or letras[k]['generada']:
        return False
    c = letras[k]['codigo']
    if c in APOSTROFOS:
        return _de_palabra(letras, k - 1) and _de_palabra(letras, k + 1)
    if c in (0x2E, 0x2C):
        return _cifra(letras, k - 1) and _cifra(letras, k + 1)
    return False


def _extender(letras, a, b):
    """La palabra de a a b, alargada a los dos lados con las letras de palabra y las que unen"""
    while a > 0:
        if _de_palabra(letras, a - 1):
            a -= 1
        elif a >= 2 and _une(letras, a - 1):
            a -= 2
        else:
            break
    n = len(letras)
    while b < n - 1:
        if _de_palabra(letras, b + 1):
            b += 1
        elif b + 2 < n and _une(letras, b + 1):
            b += 2
        else:
            break
    return a, b


def palabra(letras, i):
    """(primera, última) de la palabra de la letra i (letras y cifras seguidas, con el apóstrofo de dentro y el punto o la
    coma entre cifras; el guion parte); partida a final de renglón por el guion de PDFium, con su otra mitad. None si la
    letra no es de palabra."""
    if not 0 <= i < len(letras) or not _de_palabra(letras, i):
        return None
    a, b = _extender(letras, i, i)
    n = len(letras)
    # sigue tras el guion de PDFium: el guion, lo generado (el salto de renglón) y la otra mitad
    if b + 1 < n and letras[b + 1]['guion']:
        c = b + 2
        while c < n and letras[c]['generada']:
            c += 1
        if c < n and _de_palabra(letras, c):
            b = _extender(letras, c, c)[1]
    # viene de antes del guion de PDFium
    c = a - 1
    while c >= 0 and letras[c]['generada']:
        c -= 1
    if c >= 1 and c < a and letras[c]['guion'] and _de_palabra(letras, c - 1):
        a = _extender(letras, c - 1, c - 1)[0]
    return a, b


def _sigue_parrafo(letras, x, y):
    """Si el renglón y sigue el párrafo del renglón x, como al copiar: sin salto ni lista"""
    if salto(x, y):
        return False
    t = texto_renglon(letras, y, lambda i: True, collections.Counter())[0]
    return not empieza_lista(t)


def parrafo(letras, trozos, i):
    """(primera, última) del párrafo de la letra i, con las reglas de copiar (los renglones que se juntarían al pegar); en
    un renglón de varios trozos (una tabla), el trozo de la letra. None si la letra no está en ningún renglón."""
    rs = renglones_copia(letras, trozos)
    k = next((j for j, r in enumerate(rs) if r['primera'] <= i <= r['ultima']), None)
    if k is None:
        return None
    r = rs[k]
    if len(r['trozos']) > 1:
        t = next((t for t in r['trozos'] if t['primera'] <= i <= t['ultima']), None)
        return (t['primera'], t['ultima']) if t else (r['primera'], r['ultima'])
    a = b = k
    while a > 0 and len(rs[a - 1]['trozos']) == 1 and _sigue_parrafo(letras, rs[a - 1], rs[a]):
        a -= 1
    while b < len(rs) - 1 and len(rs[b + 1]['trozos']) == 1 and _sigue_parrafo(letras, rs[b], rs[b + 1]):
        b += 1
    return rs[a]['primera'], rs[b]['ultima']


def extremos(ancla, foco):
    """Lo seleccionado por unidades (palabras o párrafos): ancla y foco, (página, (primera, última)) de su unidad; da
    ((página, índice) del ancla, (página, índice) del foco): hacia delante, del principio de la del ancla al final de la del
    foco; hacia atrás, del final de la del ancla al principio de la del foco."""
    (pa, (a0, a1)), (pf, (f0, f1)) = ancla, foco
    if (pf, f1) >= (pa, a0):
        return (pa, a0), (pf, f1)
    return (pa, a1), (pf, f0)
