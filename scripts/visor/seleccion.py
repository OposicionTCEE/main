#!/usr/bin/env python3
"""Pruebas de selección del visor de la Mesa sobre PDFium (main/VISOR.md §8).

Cada caso es un arrastre del ratón: de un punto a otro de una página (o de dos páginas) de un PDF del corpus, y el texto
que tiene que quedar seleccionado. El script hace la selección con PDFium (a través de pypdfium2, el mismo motor que usará
la app) siguiendo la regla de selección vigente (REGLA, abajo), la compara con lo esperado y dice qué casos aciertan.

Uso (en la nube o en cualquier sitio con pypdfium2; los PDF y los casos son privados y viven en el Mac, en ~/.tcee/corpus):
    python3 -I scripts/visor/seleccion.py --corpus DIR                 # todos los casos de DIR/seleccion.json
    python3 -I scripts/visor/seleccion.py --corpus DIR --solo leroy    # solo los casos cuyo id empieza así
    python3 -I scripts/visor/seleccion.py --corpus DIR --ver /tmp/ver  # además, una imagen por caso con el arrastre
    python3 -I scripts/visor/seleccion.py --corpus DIR --palabras factura-leroy:1 [texto]   # ayuda para escribir casos

Formato de un caso (seleccion.json: {"casos": [...]}):
    {"id": "leroy-fila-1", "doc": "factura-leroy", "pagina": 1,
     "desde": {"palabra": "1", "cerca": [40, 395]}, "hasta": {"palabra": "21,00", "borde": "fin", "cerca": [560, 395]},
     "espera": "1 LISTÓN DE PINO ...", "nota": "una fila de la tabla, de punta a punta", "estado": "conocido"}
  - desde / hasta: un punto [x, y] en el espacio PDF de la página (puntos, origen abajo a la izquierda, sin girar:
    VISOR.md §5) o una palabra: {"palabra", "n" (la enésima, desde 1) o "cerca" [x, y], "borde": "inicio" |
    "fin" | "centro"}; el punto de una palabra es el centro de su primera letra (inicio), de la última (fin) o de toda
    ella (centro). Cualquiera de los dos puede llevar su propia "pagina" para los arrastres entre páginas.
  - espera: el texto que debe quedar seleccionado; se compara con los blancos (espacios, saltos de línea) juntados en
    un solo espacio, salvo con "exacto": true.
  - estado "conocido": un fallo ya sabido que una fase posterior tiene que arreglar; sale aparte y no hace fallar.
  - trozos (desde la 0.40, opcional): cuántos recuadros se pintan de lo seleccionado, sumando todas las páginas
    (partido en los huecos grandes; desde la 0.41, con la regla de columnas: seleccion_regla.seleccion_pagina).
Sale con 1 si algún caso falla (sin contar los conocidos) y con 2 si falta algo (un PDF, una palabra).

Desde la 0.40, la letra de cada punto y lo que se pinta salen de seleccion_regla.py, la copia en Python de lo que hace la
app (app/mac/Visor/Seleccion.swift), sin preguntar a PDFium: la letra de un punto es la misma que da
FPDFText_GetCharIndexAtPos (comprobado), y el texto, el mismo que FPDFText_GetText. Desde la 0.41, el texto es el de las
letras que quedan con la regla de columnas (seleccion_regla.seleccionadas): sin nada fuera, el de FPDFText_GetText.
"""
import argparse
import ctypes
import hashlib
import json
import math
import os
import sys
from importlib import metadata

import pypdfium2 as pdfium
import pypdfium2.raw as pdfium_c

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))     # seleccion_regla.py, de esta misma carpeta
import seleccion_regla  # noqa: E402

# Regla de selección vigente. v0 = la letra que hay bajo el punto con una tolerancia creciente (como PDFium) y, si no hay
# ninguna (un margen, un hueco), la letra más cercana; del primer punto al segundo en el orden de lectura de PDFium.
# Desde la 0.40, pintada partida en los huecos grandes (seleccion_regla.cajas); desde la 0.41, con la regla de columnas
# (seleccion_regla.franja y seleccion_pagina; VISOR.md §7): si en una página hay partes lado a lado, solo las de la franja
# que va del trozo donde empieza lo seleccionado al trozo donde acaba.
REGLA = '0.46: v0 con la regla de columnas (franja), pintada partida en los huecos, sin cabeceras ni pies entre páginas, con las notas al final de lo copiado y por palabras o párrafos con doble o triple clic'
TOLERANCIAS = seleccion_regla.TOLERANCIAS


class Pagina:
    """Una página con su texto, como lo ve PDFium; las cajas en el espacio PDF de la página (izquierda, abajo, derecha, arriba)."""

    def __init__(self, pdf, k):
        self.k = k
        self.p = pdf[k - 1]
        self.tp = self.p.get_textpage()
        self.n = self.tp.count_chars()
        self.letras = [chr(pdfium_c.FPDFText_GetUnicode(self.tp.raw, i)) for i in range(self.n)]
        self.cajas = [self.tp.get_charbox(i) for i in range(self.n)]
        # 0.40: las letras como LetraPDF (seleccion_regla), con las cajas en (x, y, ancho, alto)
        raw = self.tp.raw
        self.letras_regla = []
        for i in range(self.n):
            iz, ab, de, ar = self.cajas[i]
            r = pdfium_c.FS_RECTF()
            hol = (0.0, 0.0, 0.0, 0.0)
            if pdfium_c.FPDFText_GetLooseCharBox(raw, i, ctypes.byref(r)):
                hol = _entre(r.left, r.bottom, r.right, r.top)
            self.letras_regla.append(dict(
                codigo=pdfium_c.FPDFText_GetUnicode(raw, i), caja=_entre(iz, ab, de, ar), holgada=hol,
                generada=pdfium_c.FPDFText_IsGenerated(raw, i) == 1, guion=pdfium_c.FPDFText_IsHyphen(raw, i) == 1,
                angulo=pdfium_c.FPDFText_GetCharAngle(raw, i)))

    def palabras(self):
        """Tramos de letras sin blancos, en el orden de PDFium: (primer índice, último índice, texto). Una palabra partida
        con guion a final de renglón va entera y sin guion: PDFium guarda ese guion como la letra 0x02 (al copiar, U+FFFE)."""
        res, inicio = [], None
        for i, c in enumerate(self.letras + [' ']):
            if c.isspace() or c == '\x00':
                if inicio is not None:
                    res.append((inicio, i - 1, ''.join(x for x in self.letras[inicio:i] if x != '\x02')))
                    inicio = None
            elif inicio is None:
                inicio = i
        return res

    def caja_giro(self):
        """0.45: la caja efectiva de la página (FPDF_GetPageBoundingBox, como GeometriaPagina.caja), (x, y, ancho, alto) en
        el espacio PDF, y su giro (0, 90, 180 o 270)"""
        r = pdfium_c.FS_RECTF()
        caja = (0.0, 0.0, 0.0, 0.0)
        if pdfium_c.FPDF_GetPageBoundingBox(self.p.raw, ctypes.byref(r)):
            caja = _entre(r.left, r.bottom, r.right, r.top)
        vueltas = pdfium_c.FPDFPage_GetRotation(self.p.raw)      # 0…3, o −1 si falla
        return caja, 0 if vueltas < 0 else vueltas * 90

    def artefactos(self):
        """0.45: las letras cuyo objeto de texto lleva la marca «Artifact» (PDF etiquetados: cabeceras, pies, adornos), como
        DocumentoPDFium.artefactos"""
        if getattr(self, '_artefactos', None) is not None:
            return self._artefactos
        res, vistos = set(), {}
        for i in range(self.n):
            o = pdfium_c.FPDFText_GetTextObject(self.tp.raw, i)
            if not o:
                continue
            clave = ctypes.cast(o, ctypes.c_void_p).value
            if clave not in vistos:
                es = False
                for m in range(pdfium_c.FPDFPageObj_CountMarks(o)):
                    mk = pdfium_c.FPDFPageObj_GetMark(o, m)
                    largo = ctypes.c_ulong(0)
                    if not pdfium_c.FPDFPageObjMark_GetName(mk, None, 0, ctypes.byref(largo)) or largo.value < 2:
                        continue
                    buf = (ctypes.c_ushort * (largo.value // 2 + 1))()
                    if pdfium_c.FPDFPageObjMark_GetName(mk, buf, largo, ctypes.byref(largo)) and \
                            ''.join(chr(x) for x in buf if x) == 'Artifact':
                        es = True
                        break
                vistos[clave] = es
            if vistos[clave]:
                res.add(i)
        self._artefactos = res
        return res

    def trozos(self):
        """0.41: los trozos de toda la página (seleccion_regla.trozos_pagina), calculados una vez"""
        if getattr(self, '_trozos', None) is None:
            self._trozos = seleccion_regla.trozos_pagina(self.letras_regla)
        return self._trozos

    def letra_texto(self, i):
        """El texto de una letra como FPDFText_GetText: el guion de fin de renglón, U+FFFE; la letra 0, U+0000"""
        l = self.letras_regla[i]
        return '\ufffe' if l['guion'] else chr(l['codigo'])

    def indice(self, x, y):
        """La letra que toca un punto, según la regla, y cómo se ha encontrado (seleccion_regla.letra, como la app)."""
        r = seleccion_regla.letra(self.letras_regla, x, y)
        if r is None:
            return -1, 'página sin texto'
        return r


def _entre(x0, y0, x1, y1):
    """El recuadro (x, y, ancho, alto) con dos esquinas opuestas, como GeometriaPagina.entre."""
    return (min(x0, x1), min(y0, y1), abs(x0 - x1), abs(y0 - y1))


def centro(caja):
    iz, ab, de, ar = caja
    return ((iz + de) / 2, (ab + ar) / 2)


class Documento:
    def __init__(self, ruta):
        self.ruta = ruta
        self.pdf = pdfium.PdfDocument(ruta)
        self.paginas = {}

    def pagina(self, k):
        if k not in self.paginas:
            if not 1 <= k <= len(self.pdf):
                raise Falta(f'la página {k} no existe (el documento tiene {len(self.pdf)})')
            self.paginas[k] = Pagina(self.pdf, k)
        return self.paginas[k]


class Falta(Exception):
    pass


def punto(pag, ancla):
    """Un punto [x, y] o el de una palabra (ver el formato arriba)."""
    if isinstance(ancla, (list, tuple)):
        return float(ancla[0]), float(ancla[1])
    texto = ancla['palabra']
    hallados = [(a, b) for a, b, t in pag.palabras() if t == texto]
    if not hallados:
        raise Falta(f'no está la palabra «{texto}» en la página {pag.k}')
    if 'cerca' in ancla:
        cx, cy = ancla['cerca']
        hallados.sort(key=lambda ab: math.dist(centro(pag.cajas[ab[0]]), (cx, cy)))
        a, b = hallados[0]
    else:
        n = ancla.get('n', 1)
        if n > len(hallados):
            raise Falta(f'la palabra «{texto}» sale {len(hallados)} veces en la página {pag.k}, no {n}')
        a, b = hallados[n - 1]
    borde = ancla.get('borde', 'inicio')
    if borde == 'inicio':
        return centro(pag.cajas[a])
    if borde == 'fin':
        return centro(pag.cajas[b])
    cajas = pag.cajas[a:b + 1]
    return ((min(c[0] for c in cajas) + max(c[2] for c in cajas)) / 2, (min(c[1] for c in cajas) + max(c[3] for c in cajas)) / 2)


def seleccionar(doc, k0, p0, k1, p1, clics=1):
    """La selección de un arrastre: texto, tramos (página, primer índice, cuántas letras), cómo se tocó cada punto y lo
    que se pinta en cada página ({página: [cajas]}). Desde la 0.41, con la regla de columnas (seleccion_regla). Desde la
    0.46, con `clics` 2 o 3, por palabras o por párrafos (doble o triple clic en p0 y, si se arrastra, hasta p1)."""
    pa, pb = doc.pagina(k0), doc.pagina(k1)
    (i0, como0), (i1, como1) = pa.indice(*p0), pb.indice(*p1)
    seleccionar.copia = ''
    if i0 < 0 or i1 < 0:
        return '', [], (como0, como1), {}
    a, b = (k0, i0), (k1, i1)
    if clics >= 2:
        # 0.46: la unidad de cada punto, solo sobre letras de verdad (no «la más cercana»); el foco fuera de una palabra,
        # su letra
        def unidad(pag, i, como):
            if como.startswith('la más cercana'):
                return None
            if clics == 2:
                return seleccion_regla.palabra(pag.letras_regla, i)
            return seleccion_regla.parrafo(pag.letras_regla, pag.trozos(), i)
        ua = unidad(pa, i0, como0)
        if ua is None:
            return '', [], (como0, como1), {}
        uf = unidad(pb, i1, como1) or (i1, i1)
        a, b = seleccion_regla.extremos((k0, ua), (k1, uf))
    if b < a:
        a, b = b, a
    tramos = []
    for k in range(a[0], b[0] + 1):
        pag = doc.pagina(k)
        lo = a[1] if k == a[0] else 0
        hi = b[1] if k == b[0] else pag.n - 1
        if hi >= lo:
            tramos.append((k, lo, hi - lo + 1))
    # la franja solo dentro de una página: pasar a otra es cruzar el hueco grande que hay entre las dos (VISOR.md §7)
    franja = None
    if a[0] == b[0]:
        franja = seleccion_regla.franja_de(doc.pagina(a[0]).trozos(), a[1], b[1])
    # 0.45: al pasar de una página a otra, fuera las cabeceras, los pies y los números de página (seleccion_regla.quitar)
    paginas, memo = len(doc.pdf), {}

    def datos(p):
        pg = doc.pagina(p)
        caja, giro = pg.caja_giro()
        return pg.letras_regla, pg.trozos(), caja, giro

    partes, pintado, para_copiar, mover = [], {}, [], True
    for k, lo, n in tramos:
        pag = doc.pagina(k)
        # 0.45.2: lo repetido y los artefactos de cada página, también con lo seleccionado en una sola, para las notas
        rangos = seleccion_regla.de_la_pagina(k, paginas, datos, lambda p: doc.pagina(p).artefactos(), memo)
        q = seleccion_regla.quitar(rangos, k, a, b) if a[0] != b[0] else set()
        dentro, fuera = seleccion_regla.seleccion_pagina(pag.letras_regla, pag.trozos(), lo, lo + n - 1, franja, q)
        pintado[k] = [caja for (_, _, _, caja) in dentro]
        elegidas = [i for i in seleccion_regla.seleccionadas(lo, lo + n - 1, fuera) if i not in q]
        partes.append(''.join(pag.letra_texto(i) for i in elegidas))
        sin_notas = set()
        for x, y in rangos:
            sin_notas.update(range(x, y + 1))
        notas = seleccion_regla.notas_pagina(pag.letras_regla, pag.trozos(), sin_notas)
        if k == a[0] and a[1] in notas:
            mover = False       # lo seleccionado empieza en una nota: nada se mueve
        para_copiar.append((pag.letras_regla, pag.trozos(), set(elegidas).__contains__, notas))
    # 0.44: lo que se copia (seleccion_regla.copiar, la regla de Copiar.swift); 0.45.2, con las notas al final
    seleccionar.copia = seleccion_regla.copiar_con_notas(para_copiar, mover)[0]
    return '\n'.join(partes), tramos, (como0, como1), pintado


def junta(s):
    """Para comparar: blancos juntados en un espacio y fuera la marca U+FFFE con la que PDFium señala el guion de una palabra
    partida a final de renglón (la palabra queda junta al copiar, como en Chrome: VISOR.md §7)."""
    s = s.replace('￾\r\n', '').replace('￾', '').replace('\x00', '')
    return ' '.join(s.split())


def dibujar(doc, caso, p0, p1, tramos, carpeta, pintado):
    """Una imagen por página tocada: la página, la selección en azul y los dos puntos (verde el de salida, rojo el de llegada)."""
    from PIL import Image, ImageDraw
    os.makedirs(carpeta, exist_ok=True)
    k0, k1 = caso['_k0'], caso['_k1']
    for k in sorted({k0, k1} | {t[0] for t in tramos}):
        pag = doc.pagina(k)
        imagen = pag.p.render(scale=2).to_pil().convert('RGBA')
        capa = Image.new('RGBA', imagen.size, (0, 0, 0, 0))
        lapiz = ImageDraw.Draw(capa)
        ancho, alto = imagen.size

        def a_imagen(x, y):
            dx, dy = ctypes.c_int(), ctypes.c_int()
            pdfium_c.FPDF_PageToDevice(pag.p.raw, 0, 0, ancho, alto, 0, x, y, ctypes.byref(dx), ctypes.byref(dy))
            return dx.value, dy.value

        # 0.40: lo que pinta la app, no los recuadros de PDFium (FPDFText_GetRect); 0.41: con la regla de columnas
        for x, y, an, al in pintado.get(k, []):
            (x0, y0), (x1, y1) = a_imagen(x, y + al), a_imagen(x + an, y)
            lapiz.rectangle([min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)], fill=(40, 110, 255, 70))
        for kk, p, color in ((k0, p0, (0, 160, 0, 255)), (k1, p1, (220, 0, 0, 255))):
            if kk == k:
                x, y = a_imagen(*p)
                lapiz.ellipse([x - 7, y - 7, x + 7, y + 7], outline=color, width=3)
        nombre = f"{caso['id']}.png" if k0 == k1 else f"{caso['id']}-p{k}.png"
        Image.alpha_composite(imagen, capa).convert('RGB').save(os.path.join(carpeta, nombre))


def version_pdfium():
    try:
        v = metadata.version('pypdfium2')
    except metadata.PackageNotFoundError:
        v = '?'
    return f'PDFium {pdfium.PDFIUM_INFO} (pypdfium2 {v})'


def comprobar_corpus(corpus, documentos):
    """El manifiesto (corpus.json) dice qué fichero es cada documento y su suma: si no coincide, la prueba no vale."""
    malos = []
    for d in documentos.values():
        ruta = os.path.join(corpus, d['fichero'])
        if not os.path.exists(ruta):
            continue
        with open(ruta, 'rb') as f:
            if hashlib.sha256(f.read()).hexdigest() != d['sha256']:
                malos.append(d['id'])
    return malos


def palabras(corpus, documentos, que, filtro):
    ident, _, k = que.partition(':')
    d = documentos.get(ident)
    if not d:
        sys.exit(f'No hay ningún documento «{ident}» en corpus.json.')
    pag = Documento(os.path.join(corpus, d['fichero'])).pagina(int(k or 1))
    print(f'{ident}, página {pag.k}: {pag.n} letras; tamaño {pag.p.get_size()}, giro {pag.p.get_rotation()}°')
    for a, b, t in pag.palabras():
        if filtro and filtro.lower() not in t.lower():
            continue
        x, y = centro(pag.cajas[a])
        print(f'  {t!r:30} letras {a}-{b}  inicio en ({x:.1f}, {y:.1f})')


def main():
    ap = argparse.ArgumentParser(description='Pruebas de selección del visor de la Mesa (VISOR.md §8)')
    ap.add_argument('--corpus', required=True, help='carpeta con los PDF del corpus y corpus.json')
    ap.add_argument('--casos', help='fichero de casos (por defecto, seleccion.json en la carpeta del corpus)')
    ap.add_argument('--solo', help='solo los casos cuyo id empieza por esto')
    ap.add_argument('--ver', help='carpeta donde dejar una imagen por caso')
    ap.add_argument('--json', action='store_true', help='resultado en JSON')
    ap.add_argument('--palabras', metavar='DOC:PAGINA', help='lista las palabras de una página con su posición')
    ap.add_argument('filtro', nargs='?', help='con --palabras, solo las que contienen este texto')
    ap.add_argument('--escribir-copias', metavar='FICHERO',
                    help='0.44: escribe en FICHERO los casos con lo que se copia de cada uno («copia»), salvo los de las '
                         'facturas (datos personales); se compara al instalar con Copiar.swift')
    a = ap.parse_args()

    with open(os.path.join(a.corpus, 'corpus.json'), encoding='utf-8') as f:
        documentos = {d['id']: d for d in json.load(f)['documentos']}
    if a.palabras:
        palabras(a.corpus, documentos, a.palabras, a.filtro)
        return 0
    with open(a.casos or os.path.join(a.corpus, 'seleccion.json'), encoding='utf-8') as f:
        casos = [c for c in json.load(f)['casos'] if not a.solo or c['id'].startswith(a.solo)]

    malos = comprobar_corpus(a.corpus, documentos)
    abiertos, resultados = {}, []
    for c in casos:
        r = {'id': c['id'], 'estado': c.get('estado', 'normal')}
        try:
            d = documentos.get(c['doc'])
            if not d:
                raise Falta(f'el documento «{c["doc"]}» no está en corpus.json')
            ruta = os.path.join(a.corpus, d['fichero'])
            if not os.path.exists(ruta):
                raise Falta(f'falta el fichero {d["fichero"]} en la carpeta del corpus')
            doc = abiertos.get(c['doc'])
            if doc is None:
                doc = abiertos[c['doc']] = Documento(ruta)
            desde, hasta = c['desde'], c.get('hasta', c['desde'])    # 0.46: un clic (doble o triple) sin arrastrar
            k0 = desde.get('pagina', c['pagina']) if isinstance(desde, dict) else c['pagina']
            k1 = hasta.get('pagina', c['pagina']) if isinstance(hasta, dict) else c['pagina']
            c['_k0'], c['_k1'] = k0, k1
            p0, p1 = punto(doc.pagina(k0), desde), punto(doc.pagina(k1), hasta)
            texto, tramos, como, pintado = seleccionar(doc, k0, p0, k1, p1, c.get('clics', 1))
            copia = getattr(seleccionar, 'copia', '')
            if a.escribir_copias and not c['doc'].startswith('factura'):
                c['copia'] = copia
            igual = (texto == c['espera']) if c.get('exacto') else (junta(texto) == junta(c['espera']))
            # 0.44: lo que se copia, si el caso lo dice (exacto)
            if 'copia' in c and copia != c['copia']:
                igual = False
                r['copia_sale'] = copia
            # 0.40: cuántos recuadros se pintan, si el caso lo dice (0.41: con la regla de columnas)
            trozos = sum(len(v) for v in pintado.values())
            if 'trozos' in c and trozos != c['trozos']:
                igual = False
            r.update(acierta=igual, sale=texto, espera=c['espera'], como=como, trozos=trozos)
            if a.ver:
                dibujar(doc, c, p0, p1, tramos, a.ver, pintado)
        except Falta as e:
            r.update(acierta=False, falta=str(e))
        resultados.append(r)

    if a.escribir_copias:
        with open(a.casos or os.path.join(a.corpus, 'seleccion.json'), encoding='utf-8') as f:
            entero = json.load(f)
        por_id = {c['id']: c for c in casos}
        for c in entero['casos']:
            if c['id'] in por_id and 'copia' in por_id[c['id']]:
                c['copia'] = por_id[c['id']]['copia']
        with open(a.escribir_copias, 'w', encoding='utf-8') as f:
            json.dump(entero, f, ensure_ascii=False, indent=1)
            f.write('\n')
    aciertos = sum(1 for r in resultados if r['acierta'])
    fallos = [r for r in resultados if not r['acierta'] and r['estado'] != 'conocido']
    conocidos = [r for r in resultados if not r['acierta'] and r['estado'] == 'conocido']
    if a.json:
        print(json.dumps({'motor': version_pdfium(), 'regla': REGLA, 'corpus_cambiado': malos, 'resultados': resultados,
                          'aciertos': aciertos, 'fallos': len(fallos), 'conocidos': len(conocidos)}, ensure_ascii=False, indent=1))
    else:
        print(f'{version_pdfium()} · regla {REGLA} · {len(resultados)} casos')
        if malos:
            print(f'⚠ Estos PDF no coinciden con su suma de corpus.json (¿se cambió la copia?): {", ".join(malos)}')
        for r in resultados:
            marca = '✔' if r['acierta'] else ('●' if r['estado'] == 'conocido' else '✘')
            linea = f"{marca} {r['id']}"
            if r.get('falta'):
                linea += f"  FALTA: {r['falta']}"
            elif not r['acierta']:
                linea += f"\n      espera: {junta(r['espera'])[:220]}\n      sale:   {junta(r['sale'])[:220]}\n      puntos: {r['como'][0]} → {r['como'][1]}"
                linea += f"\n      trozos pintados: {r['trozos']}"
            else:
                linea += f"  ({r['trozos']} trozos pintados)"
            print(linea)
        print(f'Resultado: {aciertos} aciertos, {len(fallos)} fallos, {len(conocidos)} fallos conocidos')
    if any(r.get('falta') for r in resultados) or malos:
        return 2
    return 1 if fallos else 0


if __name__ == '__main__':
    sys.exit(main())
