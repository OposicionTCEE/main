#!/usr/bin/env python3
"""Genera app/mac/Pruebas/CasosMotor.swift: el PDF de prueba de los documentos del motor (0.17) y lo que PDFium tiene que
dar con él: tamaño visto de cada página, caja y giro, todas las letras (código, cajas, origen, marcas, ángulo y tamaño) y
qué letra toca cada punto de prueba con dos tolerancias (VISOR.md §8).

El PDF se escribe aquí a mano con una fuente Tipo 3: sus glifos son rectángulos definidos en el propio PDF, así que nada
depende de las fuentes del ordenador. Con una fuente sin incrustar (la Helvetica de casos_pdfium.py), PDFium usa en la nube
su sustituta interna («Chrom Sans OTF») y en el Mac, probablemente, la Helvetica del sistema: las cajas de las letras no
coincidirían (VISOR.md §10). Tres páginas:
  1) renglones con tildes, una palabra partida con guion a final de renglón, dos celdas lejanas (PDFium mete entre ellas
     un espacio generado) y una palabra girada 90°; la «x» no está en el /ToUnicode (PDFium la marca con error de Unicode);
  2) /Rotate 90 con una CropBox dentro de la MediaBox;
  3) vacía, con la MediaBox desplazada del origen.
Hace con pypdfium2 lo mismo que DocumentoPDFium en app/mac/Visor/Motor.swift. Hay que correrlo con el Python del entorno de
scripts/visor/pdfium_nube.sh, para que sea la misma versión de PDFium que la app; si no lo es, se para (exit 1).

Uso: /tmp/venv-pdfium/bin/python -I scripts/visor/casos_motor.py [--salida RUTA] [--pdf RUTA]
"""
import argparse
import base64
import ctypes
import datetime
import os
import sys
import tempfile
from importlib import metadata

import pypdfium2 as pdfium
import pypdfium2.raw as pdfium_c

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))     # busqueda.py, de esta misma carpeta
import busqueda  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TOLERANCIAS = (5, 20)        # las de la regla v0 de seleccion.py (la primera y la última)

# Forma de cada glifo de la fuente Tipo 3: ancho de avance y caja del d1, en milésimas del tamaño de letra
FORMAS = {
    'minuscula': (556, (40, 0, 516, 520)),
    'alta':      (556, (40, 0, 516, 720)),
    'baja':      (556, (40, -210, 516, 520)),
    'estrecha':  (222, (60, 0, 160, 720)),
    't':         (278, (20, 0, 260, 680)),
    'mayuscula': (667, (60, 0, 600, 720)),
    'acento':    (556, (40, 0, 516, 740)),
    'acento_i':  (278, (40, 0, 240, 740)),
    'punto':     (278, (80, 0, 180, 100)),
    'dospuntos': (278, (80, 0, 180, 520)),
    'guion':     (333, (40, 230, 290, 320)),
    'espacio':   (278, None),
}
# Código (WinAnsi), nombre del glifo y forma
GLIFOS = {
    32: ('space', 'espacio'), 45: ('hyphen', 'guion'), 46: ('period', 'punto'), 58: ('colon', 'dospuntos'),
    65: ('A', 'mayuscula'), 66: ('B', 'mayuscula'), 67: ('C', 'mayuscula'), 71: ('G', 'mayuscula'),
    80: ('P', 'mayuscula'), 84: ('T', 'mayuscula'), 85: ('U', 'mayuscula'),
    97: ('a', 'minuscula'), 99: ('c', 'minuscula'), 100: ('d', 'alta'), 101: ('e', 'minuscula'),
    102: ('f', 't'), 103: ('g', 'baja'), 105: ('i', 'estrecha'), 108: ('l', 'estrecha'), 110: ('n', 'minuscula'),
    111: ('o', 'minuscula'), 112: ('p', 'baja'), 113: ('q', 'baja'), 114: ('r', 'minuscula'), 115: ('s', 'minuscula'),
    116: ('t', 't'), 117: ('u', 'minuscula'), 120: ('x', 'minuscula'),
    0xE1: ('aacute', 'acento'), 0xED: ('iacute', 'acento_i'), 0xF1: ('ntilde', 'acento'), 0xF3: ('oacute', 'acento'),
}
SIN_UNICODE = 'x'            # glifo que se deja fuera del /ToUnicode


def version_fijada():
    conf = {}
    with open(os.path.join(RAIZ, 'app', 'mac', 'pdfium.conf'), encoding='utf-8') as f:
        for linea in f:
            linea = linea.strip()
            if '=' in linea and not linea.startswith('#'):
                k, v = linea.split('=', 1)
                conf[k] = v.strip('"')
    return conf['PDFIUM_VERSION_LARGA']


def literal(s):
    """Una cadena del PDF en WinAnsi, con sus caracteres especiales escapados."""
    b = s.encode('cp1252').decode('latin-1')
    return '(' + b.replace('\\', '\\\\').replace('(', '\\(').replace(')', '\\)') + ')'


def pdf_de_prueba():
    """El PDF, con su tabla xref exacta."""
    objetos = []

    def nuevo(contenido):
        objetos.append(contenido)
        return len(objetos)

    def flujo(contenido):
        return b'<< /Length %d >>\nstream\n' % len(contenido) + contenido + b'\nendstream'

    catalogo = nuevo(None)
    arbol = nuevo(None)
    procs = {}
    for forma, (ancho, caja) in FORMAS.items():
        if caja is None:
            c = b'%d 0 0 0 0 0 d1' % ancho
        else:
            x0, y0, x1, y1 = caja
            c = b'%d 0 %d %d %d %d d1 %d %d %d %d re f' % (ancho, x0, y0, x1, y1, x0, y0, x1 - x0, y1 - y0)
        procs[forma] = nuevo(flujo(c))
    con_unicode = [k for k in sorted(GLIFOS) if GLIFOS[k][0] != SIN_UNICODE]
    pares = ''.join(f'<{k:02X}> <{ord(bytes([k]).decode("cp1252")):04X}>\n' for k in con_unicode)
    cmap = ('/CIDInit /ProcSet findresource begin 12 dict begin begincmap /CIDSystemInfo << /Registry (Adobe) '
            '/Ordering (UCS) /Supplement 0 >> def /CMapName /Adobe-Identity-UCS def /CMapType 2 def '
            f'1 begincodespacerange <00> <FF> endcodespacerange {len(con_unicode)} beginbfchar\n{pares}endbfchar '
            'endcmap CMapName currentdict /CMap defineresource pop end end')
    unicode_ = nuevo(flujo(cmap.encode('ascii')))
    descriptor = nuevo(b'<< /Type /FontDescriptor /FontName /TCEEPrueba /Flags 32 /FontBBox [0 -250 1000 800] '
                       b'/ItalicAngle 0 /Ascent 800 /Descent -250 /CapHeight 720 /StemV 80 >>')
    primero, ultimo = min(GLIFOS), max(GLIFOS)
    anchos = ' '.join(str(FORMAS[GLIFOS[k][1]][0]) if k in GLIFOS else '0' for k in range(primero, ultimo + 1))
    diferencias = ' '.join(f'{k} /{GLIFOS[k][0]}' for k in sorted(GLIFOS))
    nombres = ' '.join(f'/{nombre} {procs[forma]} 0 R' for nombre, forma in GLIFOS.values())
    fuente = nuevo((f'<< /Type /Font /Subtype /Type3 /FontBBox [0 -250 1000 800] /FontMatrix [0.001 0 0 0.001 0 0] '
                    f'/CharProcs << {nombres} >> /Encoding << /Type /Encoding /Differences [{diferencias}] >> '
                    f'/FirstChar {primero} /LastChar {ultimo} /Widths [{anchos}] /FontDescriptor {descriptor} 0 R '
                    f'/ToUnicode {unicode_} 0 R /Resources << >> >>').encode('ascii'))

    def texto(renglones):
        partes = []
        for tam, x, y, s, girado in renglones:
            if girado:
                partes.append(f'BT /F1 {tam} Tf 0 1 -1 0 {x} {y} Tm {literal(s)} Tj ET')
            else:
                partes.append(f'BT /F1 {tam} Tf {x} {y} Td {literal(s)} Tj ET')
        return '\n'.join(partes).encode('latin-1')

    contenido1 = texto([(12, 20, 270, 'Una línea con año', False),
                        (12, 20, 250, 'Texto que se parte: selec-', False),
                        (12, 20, 236, 'ción final.', False),
                        (12, 20, 200, 'Celda A', False),
                        (12, 250, 200, 'Celda B', False),
                        (12, 380, 40, 'Girado', True)])
    contenido2 = texto([(18, 30, 60, 'Página girada', False)])
    recursos = b'/Resources << /Font << /F1 %d 0 R >> >>' % fuente
    f1 = nuevo(flujo(contenido1))
    f2 = nuevo(flujo(contenido2))
    p1, p2, p3 = nuevo(None), nuevo(None), nuevo(None)     # las páginas se escriben al final: enlaces e índice las nombran

    # Enlaces de la página 1 (0.18): destino directo, web, correo, programa, ir a otra página, destino con nombre y uno sin
    # acción (PDFium lo enumera, pero no lleva a ningún sitio: el motor lo deja fuera). Desde la 0.47, cinco más con el sitio
    # en la vista: /FitR en raya (abajo = arriba, como las citas del KOF), /FitR de la página entera al revés (abajo
    # 300, arriba 0), /FitH, /FitV y /FitH null (sin sitio)
    def enlace(rect, resto):
        return nuevo(b'<< /Type /Annot /Subtype /Link /Rect [%s] /Border [0 0 0] %s >>'
                     % (' '.join(str(v) for v in rect).encode('ascii'), resto))
    enlaces = [
        enlace((18, 196, 64, 210), b'/Dest [%d 0 R /XYZ 15 150 0]' % p2),
        enlace((248, 196, 294, 210), b'/A << /S /URI /URI (https://example.com/tcee?a=1) >>'),
        enlace((18, 266, 118, 282), b'/A << /S /URI /URI (mailto:alguien@example.com) >>'),
        enlace((18, 232, 72, 246), b'/A << /S /Launch /F (programa.app) >>'),
        enlace((366, 36, 384, 80), b'/A << /S /GoTo /D [%d 0 R /Fit] >>' % p3),
        enlace((200, 100, 220, 120), b'/Dest /capitulo'),
        enlace((300, 100, 320, 120), b''),
        enlace((330, 100, 350, 120), b'/Dest [%d 0 R /FitR 30 120 260 120]' % p1),
        enlace((330, 130, 350, 150), b'/Dest [%d 0 R /FitR 0 300 400 0]' % p1),
        enlace((330, 160, 350, 180), b'/A << /S /GoTo /D [%d 0 R /FitH 250] >>' % p1),
        enlace((360, 160, 380, 180), b'/Dest [%d 0 R /FitV 40]' % p1),
        enlace((330, 190, 350, 210), b'/Dest [%d 0 R /FitH null]' % p1),
    ]

    # Índice (0.18): dos niveles, títulos en PDFDocEncoding y en UTF-16BE, destino directo, acción GoTo con x nula,
    # una web (sin página), un destino con nombre y un ciclo (el último /Next vuelve al primero)
    raiz, o1, o1a, o1b, o2, o3, o4 = (nuevo(None) for _ in range(7))
    titulo16 = b'<' + ('\ufeff' + 'Página girada').encode('utf-16-be').hex().upper().encode('ascii') + b'>'
    objetos[raiz - 1] = b'<< /Type /Outlines /First %d 0 R /Last %d 0 R /Count 4 >>' % (o1, o4)
    objetos[o1 - 1] = (b'<< /Title (Primera parte) /Parent %d 0 R /Next %d 0 R /First %d 0 R /Last %d 0 R /Count 2 '
                       b'/Dest [%d 0 R /XYZ 20 280 0] >>' % (raiz, o2, o1a, o1b, p1))
    objetos[o1a - 1] = (b'<< /Title (Una l\355nea) /Parent %d 0 R /Next %d 0 R '
                        b'/A << /S /GoTo /D [%d 0 R /XYZ null 270 null] >> >>' % (o1, o1b, p1))
    objetos[o1b - 1] = b'<< /Title %s /Parent %d 0 R /Prev %d 0 R /Dest [%d 0 R /Fit] >>' % (titulo16, o1, o1a, p2)
    objetos[o2 - 1] = (b'<< /Title (Web) /Parent %d 0 R /Prev %d 0 R /Next %d 0 R '
                       b'/A << /S /URI /URI (https://example.com/indice) >> >>' % (raiz, o1, o3))
    objetos[o3 - 1] = (b'<< /Title (Vac\355a) /Parent %d 0 R /Prev %d 0 R /Next %d 0 R /Dest [%d 0 R /XYZ 60 140 0] >>'
                       % (raiz, o2, o4, p3))
    objetos[o4 - 1] = (b'<< /Title (Ciclo) /Parent %d 0 R /Prev %d 0 R /Next %d 0 R /Dest /capitulo >>'
                       % (raiz, o3, o1))

    anotaciones = b' '.join(b'%d 0 R' % e for e in enlaces)
    objetos[p1 - 1] = (b'<< /Type /Page /Parent %d 0 R /MediaBox [0 0 400 300] /Contents %d 0 R /Annots [%s] '
                       % (arbol, f1, anotaciones) + recursos + b' >>')
    objetos[p2 - 1] = (b'<< /Type /Page /Parent %d 0 R /MediaBox [0 0 300 200] /CropBox [10 20 290 180] /Rotate 90 '
                       b'/Contents %d 0 R ' % (arbol, f2) + recursos + b' >>')
    objetos[p3 - 1] = b'<< /Type /Page /Parent %d 0 R /MediaBox [50 50 250 150] >>' % arbol
    objetos[catalogo - 1] = (b'<< /Type /Catalog /Pages %d 0 R /Outlines %d 0 R '
                             b'/Dests << /capitulo [%d 0 R /XYZ 15 150 0] >> >>' % (arbol, raiz, p2))
    objetos[arbol - 1] = b'<< /Type /Pages /Kids [%d 0 R %d 0 R %d 0 R] /Count 3 >>' % (p1, p2, p3)

    salida = bytearray(b'%PDF-1.4\n')
    posiciones = []
    for i, o in enumerate(objetos, 1):
        posiciones.append(len(salida))
        salida += b'%d 0 obj\n' % i + o + b'\nendobj\n'
    xref = len(salida)
    salida += b'xref\n0 %d\n0000000000 65535 f \n' % (len(objetos) + 1)
    for p in posiciones:
        salida += b'%010d 00000 n \n' % p
    salida += b'trailer\n<< /Size %d /Root %d 0 R >>\nstartxref\n%d\n%%%%EOF\n' % (len(objetos) + 1, catalogo, xref)
    return bytes(salida)


def entre(x0, y0, x1, y1):
    """Como GeometriaPagina.entre: el recuadro (x, y, ancho, alto) con esas dos esquinas opuestas."""
    return (min(x0, x1), min(y0, y1), abs(x1 - x0), abs(y1 - y0))


def leer_pagina(doc, k):
    """Lo que dan DocumentoPDFium.tamano, .geometria y .texto para la página k (desde 1)."""
    tam = pdfium_c.FS_SIZEF()
    if not pdfium_c.FPDF_GetPageSizeByIndexF(doc.raw, k - 1, ctypes.byref(tam)):
        sys.exit(f'FPDF_GetPageSizeByIndexF falla en la página {k}')
    pagina = doc[k - 1]                       # hay que guardarla: si no, pypdfium2 la cierra enseguida
    p = pagina.raw
    r = pdfium_c.FS_RECTF()
    caja = (0.0, 0.0, 0.0, 0.0)
    if pdfium_c.FPDF_GetPageBoundingBox(p, ctypes.byref(r)):
        caja = entre(r.left, r.bottom, r.right, r.top)
    vueltas = pdfium_c.FPDFPage_GetRotation(p)
    giro = 0 if vueltas < 0 else vueltas * 90
    ancho_visto, alto_visto = pdfium_c.FPDF_GetPageWidthF(p), pdfium_c.FPDF_GetPageHeightF(p)
    if abs(ancho_visto - tam.width) > 1e-4 or abs(alto_visto - tam.height) > 1e-4:
        sys.exit(f'Página {k}: FPDF_GetPageSizeByIndexF ({tam.width} × {tam.height}) no coincide con la página cargada '
                 f'({ancho_visto} × {alto_visto}); DocumentoPDFium.tamano supone que sí.')
    tp = pdfium_c.FPDFText_LoadPage(p)
    letras = []
    for i in range(pdfium_c.FPDFText_CountChars(tp)):
        iz, de, ab, ar = (ctypes.c_double() for _ in range(4))
        cj = (0.0, 0.0, 0.0, 0.0)
        if pdfium_c.FPDFText_GetCharBox(tp, i, ctypes.byref(iz), ctypes.byref(de), ctypes.byref(ab), ctypes.byref(ar)):
            cj = entre(iz.value, ab.value, de.value, ar.value)
        rf = pdfium_c.FS_RECTF()
        hol = (0.0, 0.0, 0.0, 0.0)
        if pdfium_c.FPDFText_GetLooseCharBox(tp, i, ctypes.byref(rf)):
            hol = entre(rf.left, rf.bottom, rf.right, rf.top)
        ox, oy = ctypes.c_double(), ctypes.c_double()
        pdfium_c.FPDFText_GetCharOrigin(tp, i, ctypes.byref(ox), ctypes.byref(oy))
        letras.append(dict(
            codigo=pdfium_c.FPDFText_GetUnicode(tp, i), caja=cj, holgada=hol, origen=(ox.value, oy.value),
            generada=pdfium_c.FPDFText_IsGenerated(tp, i) == 1, guion=pdfium_c.FPDFText_IsHyphen(tp, i) == 1,
            error=pdfium_c.FPDFText_HasUnicodeMapError(tp, i) == 1, angulo=pdfium_c.FPDFText_GetCharAngle(tp, i),
            tamano=pdfium_c.FPDFText_GetFontSize(tp, i)))
    return dict(pagina=k, tamano=(tam.width, tam.height), caja=caja, giro=giro, letras=letras, tp=tp, objeto=pagina)


def centro(c):
    x, y, an, al = c
    return (x + an / 2, y + al / 2)


def puntos_de_prueba(pag):
    """Puntos en el espacio PDF: centros de algunas letras y sitios sin letra (huecos, márgenes, fuera de la página).
    Se redondean a milésimas antes de preguntar a PDFium, porque así van al fichero de Swift. Lo usa también
    casos_corpus.py, con páginas de miles de letras: de cada clase, unas pocas."""
    letras = pag['letras']
    cx, cy, can, cal = pag['caja']
    puntos = []
    if letras:
        reales = [i for i, l in enumerate(letras) if not l['generada'] and l['caja'][2] > 0 and l['caja'][3] > 0]
        paso = max(1, len(reales) // 8)
        puntos += [centro(letras[i]['caja']) for i in reales[::paso]]
        for clase, cuantos in (('guion', 3), ('error', 3), ('girada', 6)):
            elegidas = [i for i in reales if (letras[i]['angulo'] > 0.1 if clase == 'girada' else letras[i][clase])]
            puntos += [centro(letras[i]['caja']) for i in elegidas[:cuantos]]
        # en medio de un hueco con un espacio generado: entre la letra de antes y la de después
        huecos = [i for i, l in enumerate(letras) if l['generada'] and l['codigo'] == 32 and 0 < i < len(letras) - 1]
        for i in huecos[:3]:
            a, b = letras[i - 1]['caja'], letras[i + 1]['caja']
            puntos.append(((a[0] + a[2] + b[0]) / 2, a[1] + a[3] / 2))
            puntos.append((a[0] + a[2] + 1.5, a[1] + a[3] / 2))           # justo a la derecha de la letra de antes
    puntos += [(cx + 3, cy + 3), (cx + can / 2, cy + cal / 2), (cx - 100, cy - 100)]
    vistos, res = set(), []
    for x, y in puntos:
        p = (round(x, 3), round(y, 3))
        if p not in vistos:
            vistos.add(p)
            res.append(p)
    return res


def _texto_utf8(leer):
    """Una cadena que PDFium da en bytes (UTF-8 o ASCII, terminada en 0): primero la longitud, después los bytes."""
    n = leer(None, 0)
    if not n:
        return ''
    buf = ctypes.create_string_buffer(n)
    leer(buf, n)
    return buf.raw[:n].split(b'\0', 1)[0].decode('utf-8', 'replace')


def pagina_de(doc_raw, destino):
    """Como DocumentoPDFium.paginaDe: {pagina (desde 1), x, y} o None. Desde la 0.47, con el sitio de los /FitH, /FitBH,
    /FitV, /FitBV y /FitR, que GetLocationInPage no da (lo traen en su vista: FPDFDest_GetView)."""
    indice = pdfium_c.FPDFDest_GetDestPageIndex(doc_raw, destino)
    if indice < 0 or indice >= pdfium_c.FPDF_GetPageCount(doc_raw):
        return None
    hx, hy, hz = pdfium_c.FPDF_BOOL(), pdfium_c.FPDF_BOOL(), pdfium_c.FPDF_BOOL()
    x, y, z = ctypes.c_float(), ctypes.c_float(), ctypes.c_float()
    px = py = None
    if pdfium_c.FPDFDest_GetLocationInPage(destino, ctypes.byref(hx), ctypes.byref(hy), ctypes.byref(hz),
                                          ctypes.byref(x), ctypes.byref(y), ctypes.byref(z)):
        if hx.value:
            px = x.value
        if hy.value:
            py = y.value
    if px is None and py is None:
        n = ctypes.c_ulong(0)
        v = (pdfium_c.FS_FLOAT * 4)()
        vista = pdfium_c.FPDFDest_GetView(destino, ctypes.byref(n), v)
        if vista in (pdfium_c.PDFDEST_VIEW_FITH, pdfium_c.PDFDEST_VIEW_FITBH) and n.value >= 1:
            if v[0]:            # /FitH null: PDFium da 0 (sin sitio)
                py = v[0]
        elif vista in (pdfium_c.PDFDEST_VIEW_FITV, pdfium_c.PDFDEST_VIEW_FITBV) and n.value >= 1:
            if v[0]:
                px = v[0]
        elif vista == pdfium_c.PDFDEST_VIEW_FITR and n.value >= 4:
            px, py = min(v[0], v[2]), max(v[1], v[3])
    return dict(pagina=indice + 1, x=px, y=py)


def accion(doc_raw, destino, acc):
    """Como DocumentoPDFium.accion: {tipo: pagina | uri | otra, destino | texto} o None si no lleva a ningún sitio."""
    if destino:
        d = pagina_de(doc_raw, destino)
        return dict(tipo='pagina', destino=d) if d else dict(tipo='otra', texto='destino sin página')
    if not acc:
        return None
    tipo = pdfium_c.FPDFAction_GetType(acc)
    if tipo == pdfium_c.PDFACTION_GOTO:
        dd = pdfium_c.FPDFAction_GetDest(doc_raw, acc)
        d = pagina_de(doc_raw, dd) if dd else None
        return dict(tipo='pagina', destino=d) if d else dict(tipo='otra', texto='destino sin página')
    if tipo == pdfium_c.PDFACTION_URI:
        if not pdfium_c.FPDFAction_GetURIPath(doc_raw, acc, None, 0):
            return dict(tipo='otra', texto='dirección vacía')
        return dict(tipo='uri', texto=_texto_utf8(lambda b, n: pdfium_c.FPDFAction_GetURIPath(doc_raw, acc, b, n)))
    if tipo in (pdfium_c.PDFACTION_REMOTEGOTO, pdfium_c.PDFACTION_LAUNCH):
        ruta = _texto_utf8(lambda b, n: pdfium_c.FPDFAction_GetFilePath(acc, b, n))
        return dict(tipo='otra', texto=('abrir: ' if tipo == pdfium_c.PDFACTION_LAUNCH else 'otro PDF: ') + ruta)
    if tipo == pdfium_c.PDFACTION_EMBEDDEDGOTO:
        return dict(tipo='otra', texto='PDF incrustado')
    return dict(tipo='otra', texto='acción no admitida')


def se_sigue(a):
    """Como EnlacePDF.seSigue."""
    if a['tipo'] == 'pagina':
        return True
    if a['tipo'] == 'uri':
        u = a['texto']
        return ':' in u and u.split(':', 1)[0].lower() in ('http', 'https', 'file')
    return False


def enlaces(doc_raw, pagina_raw):
    """Como DocumentoPDFium.enlaces: [{caja, accion}] de las anotaciones /Link que llevan a algún sitio."""
    res = []
    pos = ctypes.c_int(0)
    enl = pdfium_c.FPDF_LINK()
    while len(res) < 10000 and pdfium_c.FPDFLink_Enumerate(pagina_raw, ctypes.byref(pos), ctypes.byref(enl)) and enl:
        r = pdfium_c.FS_RECTF()
        if not pdfium_c.FPDFLink_GetAnnotRect(enl, ctypes.byref(r)):
            continue
        a = accion(doc_raw, pdfium_c.FPDFLink_GetDest(doc_raw, enl), pdfium_c.FPDFLink_GetAction(enl))
        if a is not None:
            res.append(dict(caja=entre(r.left, r.bottom, r.right, r.top), accion=a))
    return res


def _direccion(h):
    return ctypes.cast(h, ctypes.c_void_p).value


def indice(doc_raw, maximo=3000):
    """Como DocumentoPDFium.indice: [{titulo, nivel, destino}] de arriba abajo, sin repetir marcadores ni bajar de 64."""
    res, vistos = [], set()

    def titulo(b):
        n = pdfium_c.FPDFBookmark_GetTitle(b, None, 0)
        if n <= 2:
            return ''
        buf = ctypes.create_string_buffer(n)
        pdfium_c.FPDFBookmark_GetTitle(b, buf, n)
        return buf.raw[:n].decode('utf-16-le', 'replace').split('\0', 1)[0]

    def recorrer(padre, nivel):
        hijo = pdfium_c.FPDFBookmark_GetFirstChild(doc_raw, padre)
        while hijo and len(res) < maximo and nivel < 64 and _direccion(hijo) not in vistos:
            vistos.add(_direccion(hijo))
            a = accion(doc_raw, pdfium_c.FPDFBookmark_GetDest(doc_raw, hijo), pdfium_c.FPDFBookmark_GetAction(hijo))
            destino = a['destino'] if a and a['tipo'] == 'pagina' else None
            res.append(dict(titulo=titulo(hijo), nivel=nivel, destino=destino))
            recorrer(hijo, nivel + 1)
            hijo = pdfium_c.FPDFBookmark_GetNextSibling(doc_raw, hijo)

    recorrer(None, 0)
    return res


def tiene_texto(paginas_leidas, desde=1, hasta=6):
    """Como DocumentoPDFium.tieneTexto(en: desde...hasta), con las letras de cada página ya leídas ({k: [letras]})."""
    n = len(paginas_leidas)
    if n == 0:
        return True
    for k in range(max(1, desde), min(n, hasta) + 1):
        for l in paginas_leidas[k]:
            e = busqueda.escalar(l['codigo'])
            if not l['generada'] and not (e is not None and ord(e) in busqueda.BLANCOS):
                return True
    return False


def cadena_swift(t):
    """Una cadena para el código de Swift, con comillas, barras y caracteres de control escapados."""
    res = []
    for c in t:
        if c in '"\\':
            res.append('\\' + c)
        elif ord(c) < 32 or ord(c) == 127:
            res.append('\\u{%x}' % ord(c))
        else:
            res.append(c)
    return '"' + ''.join(res) + '"'


# Lo que se busca en el PDF de prueba (0.18): mayúsculas y tildes, la palabra partida, celdas lejanas, todas las «a»,
# texto girado, la letra sin Unicode, blancos de más, un salto de renglón, otra página, nada y blancos solos
CONSULTAS = ['LINEA', 'selección', 'celda a celda', 'a', 'GIRADO', 'x', '  una   línea  ', 'año texto', 'con año',
             'pagina girada', 'no está', '   ']


def numero(v):
    """Un número para Swift, sin ceros de más (300.0 → 300)."""
    v = round(float(v), 4)
    if v == 0:
        return '0'
    return str(int(v)) if v == int(v) else repr(v)


def rc(c):
    return 'rc(' + ', '.join(numero(v) for v in c) + ')'


def opcional(v):
    """Un CGFloat? para Swift."""
    return 'nil' if v is None else numero(v)


def destino_swift(d):
    return 'nil' if d is None else f'dp({d["pagina"]}, {opcional(d["x"])}, {opcional(d["y"])})'


def accion_swift(a):
    if a['tipo'] == 'pagina':
        return f'.pagina({destino_swift(a["destino"])})'
    return f'.{"uri" if a["tipo"] == "uri" else "otra"}({cadena_swift(a["texto"])})'


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--salida', default=os.path.join(RAIZ, 'app', 'mac', 'Pruebas', 'CasosMotor.swift'))
    ap.add_argument('--pdf', help='guardar también el PDF de prueba aquí, para mirarlo')
    a = ap.parse_args()

    if str(pdfium.PDFIUM_INFO) != version_fijada():
        sys.exit(f'Este PDFium es {pdfium.PDFIUM_INFO} y la app usa {version_fijada()} (app/mac/pdfium.conf): '
                 'corre el script con el Python de scripts/visor/pdfium_nube.sh.')

    datos_pdf = pdf_de_prueba()
    if a.pdf:
        with open(a.pdf, 'wb') as f:
            f.write(datos_pdf)
    with tempfile.NamedTemporaryFile(suffix='.pdf', delete=False) as f:
        f.write(datos_pdf)
        ruta = f.name
    doc = pdfium.PdfDocument(ruta)
    paginas = []
    for k in range(1, len(doc) + 1):
        pag = leer_pagina(doc, k)
        pag['puntos'] = []
        for x, y in puntos_de_prueba(pag):
            for t in TOLERANCIAS:
                i = pdfium_c.FPDFText_GetCharIndexAtPos(pag['tp'], x, y, t, t)
                if i < -1:
                    sys.exit(f'FPDFText_GetCharIndexAtPos da {i} en la página {k}')
                pag['puntos'].append((x, y, t, i))
        pag['enlaces'] = enlaces(doc.raw, pag['objeto'].raw)
        pdfium_c.FPDFText_ClosePage(pag.pop('tp'))
        pag.pop('objeto')
        paginas.append(pag)
    n_paginas = len(doc)
    entradas = indice(doc.raw)
    doc.close()
    os.unlink(ruta)

    letras_de = {p['pagina']: p['letras'] for p in paginas}
    tiene = [(d, h, tiene_texto(letras_de, d, h)) for d, h in ((1, 6), (3, 3), (2, 2))]
    busquedas = []
    for q in CONSULTAS:
        hallazgos = []
        for pag in paginas:
            hallazgos += [(pag['pagina'], pri, ult, cj) for pri, ult, cj in busqueda.buscar(q, pag['letras'])]
        busquedas.append((q, hallazgos))

    # Lo que el PDF tiene que tener para que las pruebas prueben algo
    p1 = paginas[0]['letras']
    marcas = {m: sum(1 for l in p1 if l[m]) for m in ('generada', 'guion', 'error')}
    girada = sum(1 for l in p1 if l['angulo'] > 0.1)
    espacios_generados = sum(1 for l in p1 if l['generada'] and l['codigo'] == 32)
    if min(marcas.values()) == 0 or girada == 0 or espacios_generados == 0 or paginas[2]['letras']:
        sys.exit(f'El PDF de prueba ya no tiene todos los casos: {marcas}, giradas {girada}, '
                 f'espacios generados {espacios_generados}, letras en la página 3 {len(paginas[2]["letras"])}')
    tipos = sorted({e['accion']['tipo'] for e in paginas[0]['enlaces']})
    hallados = dict((q, len(h)) for q, h in busquedas)
    # 0.47: los cinco con el sitio en la vista, con lo que tienen que dar (x, y)
    vistas = [(e['accion']['destino']['x'], e['accion']['destino']['y']) for e in paginas[0]['enlaces'][-5:]
              if e['accion']['tipo'] == 'pagina']
    if ([tuple(None if c is None else round(c, 3) for c in v) for v in vistas]
            != [(30, 120), (0, 300), (None, 250), (40, None), (None, None)]):
        sys.exit(f'Los destinos /FitR, /FitH y /FitV del PDF de prueba no dan lo previsto: {vistas}')
    if (len(entradas) != 6 or tipos != ['otra', 'pagina', 'uri'] or len(paginas[0]['enlaces']) != 11
            or hallados['selección'] != 1 or hallados['LINEA'] != 1 or hallados['no está'] or hallados['   ']
            or [t for _, _, t in tiene] != [True, False, True]):
        sys.exit(f'El índice, los enlaces o las búsquedas del PDF de prueba no son los previstos: {len(entradas)} '
                 f'entradas, enlaces {tipos} ({len(paginas[0]["enlaces"])}), hallazgos {hallados}, texto {tiene}')

    hoy = datetime.date.today().isoformat()
    origen = f'PDFium {pdfium.PDFIUM_INFO}, pypdfium2 {metadata.version("pypdfium2")}, {hoy}'
    b64 = base64.b64encode(datos_pdf).decode('ascii')
    trozos = [b64[i:i + 100] for i in range(0, len(b64), 100)]
    s = []
    s.append('// Generado por scripts/visor/casos_motor.py: no editar a mano (se rehace con ese script).')
    s.append(f'// Casos sacados de {origen}.')
    s.append('// El PDF de prueba de los documentos del motor (tres páginas, escrito a mano con una fuente Tipo 3 que va dentro')
    s.append('// del PDF, enlaces e índice) y lo que PDFium tiene que dar con él; las búsquedas, con scripts/visor/busqueda.py.')
    s.append('// Los usa app/mac/Pruebas/PruebasMotor.swift.')
    s.append('')
    s.append('import CoreGraphics')
    s.append('')
    s.append('// Una sola firma por constructor: el compilador resuelve rápido cientos de casos (como en CasosCoordenadas.swift).')
    s.append('private func rc(_ x: CGFloat, _ y: CGFloat, _ ancho: CGFloat, _ alto: CGFloat) -> CGRect {')
    s.append('    CGRect(x: x, y: y, width: ancho, height: alto)')
    s.append('}')
    s.append('private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }')
    s.append('private func tm(_ ancho: CGFloat, _ alto: CGFloat) -> CGSize { CGSize(width: ancho, height: alto) }')
    s.append('/// Una letra: código, caja, caja holgada, origen, marcas («g» generada, «h» guion, «e» error de Unicode), ángulo y tamaño.')
    s.append('private func le(_ codigo: UInt32, _ caja: CGRect, _ holgada: CGRect, _ origen: CGPoint, _ marcas: String,')
    s.append('                _ angulo: Float, _ tamano: Double) -> LetraEsperada {')
    s.append('    LetraEsperada(codigo: codigo, caja: caja, holgada: holgada, origen: origen, generada: marcas.contains("g"),')
    s.append('                  guion: marcas.contains("h"), error: marcas.contains("e"), angulo: angulo, tamano: tamano)')
    s.append('}')
    s.append('/// Un punto, la tolerancia y la letra que tiene que tocar (−1: ninguna).')
    s.append('private func pe(_ x: CGFloat, _ y: CGFloat, _ tolerancia: CGFloat, _ letra: Int) -> PuntoEsperado {')
    s.append('    PuntoEsperado(punto: CGPoint(x: x, y: y), tolerancia: tolerancia, letra: letra < 0 ? nil : letra)')
    s.append('}')
    s.append('private func dp(_ pagina: Int, _ x: CGFloat?, _ y: CGFloat?) -> DestinoPDF { DestinoPDF(pagina: pagina, x: x, y: y) }')
    s.append('private func ei(_ titulo: String, _ nivel: Int, _ destino: DestinoPDF?) -> EntradaIndice {')
    s.append('    EntradaIndice(titulo: titulo, nivel: nivel, destino: destino)')
    s.append('}')
    s.append('private func en(_ caja: CGRect, _ accion: AccionEnlace) -> EnlacePDF { EnlacePDF(caja: caja, accion: accion) }')
    s.append('private func ha(_ pagina: Int, _ primera: Int, _ ultima: Int, _ cajas: [CGRect]) -> Hallazgo {')
    s.append('    Hallazgo(pagina: pagina, primera: primera, ultima: ultima, cajas: cajas)')
    s.append('}')
    s.append('')
    s.append(f'let origenCasosMotor = "{origen}"')
    s.append('')
    s.append(f'let paginasPDFMotor = {n_paginas}')
    s.append('')
    s.append('let pdfMotorBase64 = ""')
    for t in trozos:
        s.append(f'    + "{t}"')
    s.append('')
    s.append('let casosMotor: [CasoPaginaMotor] = [')
    for pag in paginas:
        s.append(f'    CasoPaginaMotor(pagina: {pag["pagina"]}, tamano: tm({numero(pag["tamano"][0])}, {numero(pag["tamano"][1])}), '
                 f'caja: {rc(pag["caja"])}, giro: {pag["giro"]}, letras: [')
        for l in pag['letras']:
            m = ('g' if l['generada'] else '') + ('h' if l['guion'] else '') + ('e' if l['error'] else '')
            s.append(f'        le({l["codigo"]}, {rc(l["caja"])}, {rc(l["holgada"])}, '
                     f'pt({numero(l["origen"][0])}, {numero(l["origen"][1])}), "{m}", {numero(l["angulo"])}, {numero(l["tamano"])}),')
        s.append('    ], puntos: [')
        for x, y, t, i in pag['puntos']:
            s.append(f'        pe({numero(x)}, {numero(y)}, {t}, {i}),')
        s.append('    ]),')
    s.append(']')
    s.append('')
    s.append('/// El índice, de arriba abajo: el último marcador vuelve al primero (un ciclo) y el motor tiene que parar ahí.')
    s.append('let indiceMotor: [EntradaIndice] = [')
    for e in entradas:
        s.append(f'    ei({cadena_swift(e["titulo"])}, {e["nivel"]}, {destino_swift(e["destino"])}),')
    s.append(']')
    s.append('')
    s.append('/// Los enlaces de cada página, en orden, y si la Mesa los sigue.')
    s.append('let enlacesMotor: [CasoEnlacesMotor] = [')
    for pag in paginas:
        lista = ', '.join(f'en({rc(e["caja"])}, {accion_swift(e["accion"])})' for e in pag['enlaces'])
        siguen = ', '.join('true' if se_sigue(e['accion']) else 'false' for e in pag['enlaces'])
        s.append(f'    CasoEnlacesMotor(pagina: {pag["pagina"]}, enlaces: [{lista}], seSiguen: [{siguen}]),')
    s.append(']')
    s.append('')
    s.append('/// tieneTexto(en: desde...hasta).')
    s.append('let tieneTextoMotor: [CasoTieneTexto] = [')
    for d, h, t in tiene:
        s.append(f'    CasoTieneTexto(desde: {d}, hasta: {h}, tiene: {"true" if t else "false"}),')
    s.append(']')
    s.append('')
    s.append('/// Lo buscado en todo el documento y dónde está (página, primera y última letra, un recuadro por renglón).')
    s.append('let busquedasMotor: [CasoBusqueda] = [')
    for q, hs in busquedas:
        lista = ', '.join(f'ha({pg}, {pri}, {ult}, [{", ".join(rc(c) for c in cj)}])' for pg, pri, ult, cj in hs)
        s.append(f'    CasoBusqueda(consulta: {cadena_swift(q)}, hallazgos: [{lista}]),')
    s.append(']')
    s.append('')
    with open(a.salida, 'w', encoding='utf-8') as f:
        f.write('\n'.join(s))
    total_letras = sum(len(p['letras']) for p in paginas)
    total_puntos = sum(len(p['puntos']) for p in paginas)
    print(f'{a.salida}: {n_paginas} páginas, {total_letras} letras, {total_puntos} puntos ({origen}); '
          f'página 1: {marcas["generada"]} generadas, {marcas["guion"]} guion, {marcas["error"]} con error de Unicode, '
          f'{girada} giradas; índice {len(entradas)}, enlaces {[len(p["enlaces"]) for p in paginas]}, '
          f'hallazgos {hallados}, texto {tiene}')


if __name__ == '__main__':
    main()
