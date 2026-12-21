#!/usr/bin/env python3
"""Genera app/mac/Pruebas/CasosMarcas.swift (0.48, F4; VISOR.md §7b): un PDF de prueba con anotaciones como las de Acrobat,
Vista Previa y la Mesa, y lo que el motor tiene que dar con él:
  - las marcas de la página 1 con el dibujo de la Mesa (DocumentoPDFium.marcas: el color, el de la Mesa);
  - las del documento con el color de su programa (MotorPDFium.leerMarcas), ya juntas como Marcas.juntar;
  - la geometría de las páginas con marcas;
  - unos píxeles de la página 1 dibujada con el dibujo de la Mesa (AnotacionesPDFium.homogeneizar) y cuántas cambia; desde la
    0.48.1, los resaltados los pinta la Mesa (PintorMarcas: cada marca de una vez, multiplicando), aquí con la misma cuenta;
  - los casos de la regla de los renglones de un resaltado (Marcas.franjas, 0.48.1), sacados de su copia de aquí (`franjas`);
  - 0.49: los subrayados y tachados, también pintados por la Mesa (la raya de PDFium), y un diario (marcas sin guardar) para la
    página 1: una marca del PDF cambiada, otra borrada, un trazo a mano borrado, un tachado nuevo y el comentario de una nota,
    con lo que tiene que dar la página dibujada otra vez (DocumentoPDFium.ponerDiario);
  - 0.51: las notas, todas con el icono de la Mesa (IconoNota: aquí, su relleno y uno de sus renglones), y en el diario, el
    cuadro de texto movido (deja de dibujarlo PDFium: su sitio de antes, en blanco) y la nota escondida (DiarioMarcas.ocultas).
    La letra de los cuadros que pinta la Mesa (CoreText) no se mira aquí: la prueban sus casos en PruebasMarcas.swift.
El texto va con la fuente Tipo 3 de casos_motor.py (sus glifos, dentro del PDF: nada depende de las fuentes del ordenador).
Hace con pypdfium2 lo mismo que AnotacionesPDFium en app/mac/Visor/Motor.swift. Los colores de la Mesa de las marcas de
prueba van aquí escritos (la regla, ColorMarca, la prueban sus casos en PruebasMarcas.swift y en app/pruebas/ver_mesa.js).
Hay que correrlo con el Python de scripts/visor/pdfium_nube.sh (la misma versión de PDFium que la app; si no, se para).

Uso: /tmp/venv-pdfium/bin/python -I scripts/visor/casos_marcas.py [--salida RUTA] [--pdf RUTA]
"""
import argparse
import base64
import ctypes
import datetime
import math
import os
import sys
import tempfile
from importlib import metadata

import pypdfium2 as pdfium
import pypdfium2.raw as c

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import casos_motor  # noqa: E402  (la fuente Tipo 3, `literal` y la versión fijada)

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TAM = 12
# Los colores de la Mesa de las marcas de prueba (ColorMarca.paraDibujar): (r, g, b, alfa de 0 a 255)
MESA = {
    'tcee-1': (0xF2, 0xC9, 0x4C, 115),      # resaltado #FFC100 (el amarillo de Acrobat) → el amarillo de la Mesa, 0,45
    'subrayado': (0xE0, 0x31, 0x31, 255),   # subrayado #DB3425 → el rojo de la Mesa (sus rayas)
    'tcee-3': (0xE0, 0x31, 0x31, 255),      # tachado #F86464 → siempre el rojo de la Mesa
    'mensaje-1': (0xD6, 0x33, 0x6C, 115),   # resaltado con «Mensaje para un agente…» → magenta
    'oculta': (0x6F, 0xCF, 0x97, 115),      # resaltado escondido (#00CC66, verde) → el verde de la Mesa (no se ve)
    'solapado': (0xF2, 0xC9, 0x4C, 115),    # 0.48.1: resaltado de renglones que se pisan (como los de un escaneado con OCR)
}
# Los de las que no tienen /NM, por su clase
MESA_CLASE = {
    'Underline': (0xE0, 0x31, 0x31, 255),   # subrayado #DB3425 → el rojo de la Mesa (sus rayas)
    'Text': (0xF2, 0xC9, 0x4C, 255),        # 0.51: la nota #FFFF00 → el amarillo de la Mesa, opaco
}
# La opacidad con que pinta la Mesa los resaltados (ColorMarca.opacidadResaltado)
OPACIDAD_RESALTADO = 0.45
# 0.49: las formas de las marcas de texto (FormaMarca) y la raya de PDFium (PintorMarcas.grueso y subida)
FORMAS = {'Highlight': 'resaltado', 'Underline': 'subrayado', 'StrikeOut': 'tachado', 'Text': 'nota', 'FreeText': 'texto'}
DE_RENGLONES = ('resaltado', 'subrayado', 'tachado')
GRUESO, SUBIDA = 1.0, 1.0
# 0.51: el icono de las notas (IconoNota, en un cuadrado de lado 1 de arriba abajo): su cuerpo (x0, y0, x1, y1), el grueso
# del filo y de los renglones, la altura de los renglones y de dónde a dónde van, y lo oscuro de ellos
NOTA_CUERPO = (0.06, 0.08, 0.94, 0.70)
NOTA_GRUESO = 0.06
NOTA_RENGLONES = (0.30, 0.47)
NOTA_DESDE, NOTA_HASTA = 0.24, 0.76
NOTA_OSCURO = 0.6
# Medio píxel de la página dibujada a escala 2, en puntos: lo que se aparta del centro de un píxel lo que lo colorea (para no
# mirar los bordes del icono, que van suavizados)
PIXEL = 0.25
# 0.51: dónde se mueve el cuadro de texto de la página 1 en el diario de prueba (a la izquierda, donde no tapa nada que se mire)
CUADRO_MOVIDO = (20, 165, 110, 185)
# 0.49: el tachado nuevo del diario de prueba (sobre la ventanita del resaltado, que no se dibuja) y el trazo a mano borrado
NUEVO_TACHADO = (100, 15, 180, 35)
PUNTO_TRAZO = (225, 40)
# 0.48.1: entradas de los casos de Marcas.franjas (x0, y0, x1, y1 en el espacio del PDF); lo esperado sale de `franjas`
CASOS_FRANJAS = [
    # tres renglones de un escaneado con OCR, como los guarda Acrobat: 22,4 de alto, a 13 de distancia
    [(20, 40.8, 90, 63.2), (20, 27.8, 90, 50.2), (20, 14.8, 90, 37.2)],
    # el párrafo de la captura del usuario (20/12/2026; página 23 del tema 9 de CECO, sus 9 cuadriláteros, con un decimal)
    [(118.4, 227.2, 156.3, 249.6), (182.2, 227.2, 261.8, 249.6), (118.4, 203.1, 501.2, 225.6), (118.8, 189.9, 501.2, 212.6),
     (120.6, 177.1, 501.2, 199.5), (120.6, 164.1, 500.9, 186.6), (120.2, 151.1, 499.1, 173.5), (118.8, 138.0, 499.6, 160.4),
     (120.6, 125.0, 182.2, 147.4)],
    # un PDF anotado con Vista Previa: renglones que se pisan un poco (0,8 de 15,8)
    [(56.7, 188.6, 259.7, 204.4), (56.7, 173.6, 382.9, 189.4), (56.7, 158.6, 327.6, 174.4), (56.7, 143.6, 405.7, 159.4)],
    # trozos de un mismo renglón con alturas distintas: los que se tocan, juntos; el de después de un hueco, aparte
    [(10, 100, 50, 112), (45, 99, 75, 113), (75, 100, 95, 112), (100, 100, 110, 112)],
    # dos columnas a distinta altura (se pisan menos de la mitad y no a lo ancho): como estaban
    [(10, 100, 60, 122), (100, 115, 150, 137)],
    # renglones con hueco entre ellos: como estaban, el de arriba primero
    [(10, 85, 60, 95), (10, 100, 60, 110)],
    # un trozo dentro de otro (se pisan entero): uno
    [(10, 100, 60, 114), (20, 102, 30, 112)],
    # un renglón que pisa a otro solo en parte a lo ancho: se parten igual
    [(10, 100, 60, 122), (50, 113, 120, 135)],
    # vacío y sin alto
    [],
    [(0, 0, 10, 0)],
]


def ancho(s):
    """El ancho de un texto con la fuente Tipo 3, en puntos"""
    total = 0
    for ch in s:
        k = ord(ch.encode('cp1252'))
        total += casos_motor.FORMAS[casos_motor.GLIFOS[k][1]][0]
    return total * TAM / 1000


def renglon(x, base, s, mas=14):
    """El cuadrilátero de un renglón (con `mas` puntos de más a la derecha) y su recuadro: (quad, rect)"""
    x0, x1, y0, y1 = x - 2, x + ancho(s) + mas, base - 4, base + 11
    return (x0, y1, x1, y1, x0, y0, x1, y0), (x0, y0, x1, y1)


def pdf_de_prueba():
    objetos = []

    def nuevo(contenido):
        objetos.append(contenido)
        return len(objetos)

    def flujo(contenido, extra=b''):
        return b'<< /Length %d %s>>\nstream\n' % (len(contenido), extra) + contenido + b'\nendstream'

    def num(v):
        return ('%.3f' % v).rstrip('0').rstrip('.').encode('ascii')

    def arr(vs):
        return b'[' + b' '.join(num(v) for v in vs) + b']'

    catalogo = nuevo(None)
    arbol = nuevo(None)
    # la fuente Tipo 3 de casos_motor.py
    procs = {}
    for forma, (av, caja) in casos_motor.FORMAS.items():
        if caja is None:
            cc = b'%d 0 0 0 0 0 d1' % av
        else:
            x0, y0, x1, y1 = caja
            cc = b'%d 0 %d %d %d %d d1 %d %d %d %d re f' % (av, x0, y0, x1, y1, x0, y0, x1 - x0, y1 - y0)
        procs[forma] = nuevo(flujo(cc))
    glifos = casos_motor.GLIFOS
    con_unicode = [k for k in sorted(glifos) if glifos[k][0] != casos_motor.SIN_UNICODE]
    pares = ''.join(f'<{k:02X}> <{ord(bytes([k]).decode("cp1252")):04X}>\n' for k in con_unicode)
    cmap = ('/CIDInit /ProcSet findresource begin 12 dict begin begincmap /CIDSystemInfo << /Registry (Adobe) '
            '/Ordering (UCS) /Supplement 0 >> def /CMapName /Adobe-Identity-UCS def /CMapType 2 def '
            f'1 begincodespacerange <00> <FF> endcodespacerange {len(con_unicode)} beginbfchar\n{pares}endbfchar '
            'endcmap CMapName currentdict /CMap defineresource pop end end')
    unicode_ = nuevo(flujo(cmap.encode('ascii')))
    primero, ultimo = min(glifos), max(glifos)
    anchos = ' '.join(str(casos_motor.FORMAS[glifos[k][1]][0]) if k in glifos else '0' for k in range(primero, ultimo + 1))
    diferencias = ' '.join(f'{k} /{glifos[k][0]}' for k in sorted(glifos))
    nombres = ' '.join(f'/{nombre} {procs[forma]} 0 R' for nombre, forma in glifos.values())
    fuente = nuevo((f'<< /Type /Font /Subtype /Type3 /FontBBox [0 -250 1000 800] /FontMatrix [0.001 0 0 0.001 0 0] '
                    f'/CharProcs << {nombres} >> /Encoding << /Type /Encoding /Differences [{diferencias}] >> '
                    f'/FirstChar {primero} /LastChar {ultimo} /Widths [{anchos}] '
                    f'/ToUnicode {unicode_} 0 R /Resources << >> >>').encode('ascii'))
    recursos = b'/Resources << /Font << /F1 %d 0 R >> >>' % fuente

    def texto(renglones):
        return '\n'.join(f'BT /F1 {TAM} Tf {x} {y} Td {casos_motor.literal(s)} Tj ET' for x, y, s in renglones).encode('latin-1')

    r1 = [(20, 150, 'Una linea resaltada'), (20, 130, 'otra linea resaltada'), (20, 100, 'una linea de rasgo'),
          (20, 70, 'una linea cortada'), (160, 125, 'un recado')]
    r2 = [(20, 150, 'segunda linea cortada')]
    f1 = nuevo(flujo(texto(r1)))
    f2 = nuevo(flujo(texto(r2)))
    p1, p2 = nuevo(None), nuevo(None)

    q1a, c1a = renglon(20, 150, 'Una linea resaltada')
    q1b, c1b = renglon(20, 130, 'otra linea resaltada')
    rect1 = (min(c1a[0], c1b[0]), min(c1a[1], c1b[1]), max(c1a[2], c1b[2]), max(c1a[3], c1b[3]))
    # el dibujo propio de un resaltado de Acrobat: un formulario con el color y la opacidad (multiplicando)
    dibujo = (b'/G0 gs 1 0.757 0 rg %s %s %s %s re f %s %s %s %s re f'
              % (num(c1a[0]), num(c1a[1]), num(c1a[2] - c1a[0]), num(c1a[3] - c1a[1]),
                 num(c1b[0]), num(c1b[1]), num(c1b[2] - c1b[0]), num(c1b[3] - c1b[1])))
    ap1 = nuevo(flujo(dibujo, b'/Type /XObject /Subtype /Form /BBox %s /Resources << /ExtGState << /G0 << /BM /Multiply '
                              b'/CA 0.4 /ca 0.4 >> >> >> ' % arr(rect1)))
    anotaciones = []

    def anot(cuerpo):
        k = nuevo(b'<< /Type /Annot ' + cuerpo + b' >>')
        anotaciones.append(k)
        return k

    resaltado = anot(b'/Subtype /Highlight /NM (tcee-1) /Rect %s /QuadPoints %s /C [1 0.757 0] /CA 0.4 '
                     b'/Contents (Un comentario) /T (Ana) /AP << /N %d 0 R >>' % (arr(rect1), arr(q1a + q1b), ap1))
    q2, c2 = renglon(20, 100, 'una linea de rasgo')
    anot(b'/Subtype /Underline /Rect %s /QuadPoints %s /C [0.859 0.204 0.145]' % (arr(c2), arr(q2)))
    q3, c3 = renglon(20, 70, 'una linea cortada')
    anot(b'/Subtype /StrikeOut /NM (tcee-3) /Rect %s /QuadPoints %s /C [0.973 0.392 0.392]' % (arr(c3), arr(q3)))
    q4, c4 = renglon(160, 125, 'un recado', mas=40)
    anot(b'/Subtype /Highlight /NM (mensaje-1) /Rect %s /QuadPoints %s /C [1 0.757 0] '
         b'/Contents (Mensaje para un agente [3.A.43]: mira esto)' % (arr(c4), arr(q4)))
    q5 = (200, 112, 285, 112, 200, 92, 285, 92)
    anot(b'/Subtype /Highlight /NM (oculta) /F 2 /Rect [200 92 285 112] /QuadPoints %s /C [0 0.8 0.4]' % arr(q5))
    # 0.48.1: tres renglones que se pisan (los de CASOS_FRANJAS[0]): con PDFium, el color iba dos veces donde se pisaban
    q7 = []
    for x0, y0, x1, y1 in CASOS_FRANJAS[0]:
        q7 += [x0, y1, x1, y1, x0, y0, x1, y0]
    anot(b'/Subtype /Highlight /NM (solapado) /Rect [20 14.8 90 63.2] /QuadPoints %s /C [1 0.757 0]' % arr(q7))
    anot(b'/Subtype /FreeText /Rect [200 160 290 190] /DA (/Helv 11 Tf 0.11 0.11 0.12 rg) /Contents (Hola, caja)')
    anot(b'/Subtype /Text /Rect [270 10 290 30] /Name /Comment /Contents (Una nota) /C [1 1 0]')
    anot(b'/Subtype /Ink /Rect [200 20 250 60] /InkList [[200 20 250 60]] /C [0 0 1] /BS << /W 2 >>')
    anot(b'/Subtype /Popup /Rect [100 10 180 50] /Parent %d 0 R' % resaltado)
    anot(b'/Subtype /Link /Rect [0 0 10 10] /Border [0 0 0] /Dest [%d 0 R /Fit]' % p2)
    q6, c6 = renglon(20, 150, 'segunda linea cortada')
    tachado2 = nuevo(b'<< /Type /Annot /Subtype /StrikeOut /NM (tcee-3) /Rect %s /QuadPoints %s /C [0.973 0.392 0.392] >>'
                     % (arr(c6), arr(q6)))
    objetos[p1 - 1] = (b'<< /Type /Page /Parent %d 0 R /MediaBox [0 0 300 200] /Contents %d 0 R /Annots [%s] '
                       % (arbol, f1, b' '.join(b'%d 0 R' % k for k in anotaciones)) + recursos + b' >>')
    objetos[p2 - 1] = (b'<< /Type /Page /Parent %d 0 R /MediaBox [0 0 300 200] /Contents %d 0 R /Annots [%d 0 R] '
                       % (arbol, f2, tachado2) + recursos + b' >>')
    objetos[catalogo - 1] = b'<< /Type /Catalog /Pages %d 0 R >>' % arbol
    objetos[arbol - 1] = b'<< /Type /Pages /Kids [%d 0 R %d 0 R] /Count 2 >>' % (p1, p2)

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
    puntos = {
        # (x, y) del PDF donde mirar el color: en cada marca, a la derecha de su texto (sin letras debajo)
        'resaltado': (c1a[2] - 6, 156),
        'mensaje': (c4[2] - 10, 130),
        'oculta': (240, 100),
        'solapado': (60, 47),               # 0.48.1: donde se pisaban los dos primeros renglones (de 40,8 a 50,2)
        'subrayado': (40, 97.2),            # 0.49: en su raya (de 96,5 a 97,5: su renglón empieza en 96)
        'tachado': (40, 73.7),              # 0.49: en su raya (de 73 a 74: la mitad de su renglón, de 66 a 81)
    }
    return bytes(salida), puntos


# ---------------------------------------------------------------- lo mismo que AnotacionesPDFium (Motor.swift)
CLASES = {c.FPDF_ANNOT_HIGHLIGHT: 'Highlight', c.FPDF_ANNOT_UNDERLINE: 'Underline', c.FPDF_ANNOT_STRIKEOUT: 'StrikeOut',
          c.FPDF_ANNOT_FREETEXT: 'FreeText', c.FPDF_ANNOT_TEXT: 'Text', c.FPDF_ANNOT_SQUIGGLY: 'Squiggly',
          c.FPDF_ANNOT_INK: 'Ink', c.FPDF_ANNOT_SQUARE: 'Square', c.FPDF_ANNOT_CIRCLE: 'Circle', c.FPDF_ANNOT_LINE: 'Line',
          c.FPDF_ANNOT_POLYGON: 'Polygon', c.FPDF_ANNOT_POLYLINE: 'PolyLine', c.FPDF_ANNOT_STAMP: 'Stamp',
          c.FPDF_ANNOT_CARET: 'Caret'}
TIPOS = {'Highlight': 'resaltado', 'Underline': 'subrayado', 'StrikeOut': 'tachado', 'FreeText': 'texto', 'Text': 'nota'}
DE_LINEAS = {'resaltado', 'subrayado', 'tachado'}


def texto_de(a, clave):
    n = c.FPDFAnnot_GetStringValue(a, clave.encode('utf-8'), None, 0)
    if n <= 2:
        return ''
    buf = (c.FPDF_WCHAR * (n // 2 + 1))()
    c.FPDFAnnot_GetStringValue(a, clave.encode('utf-8'), buf, (n // 2 + 1) * 2)
    unidades = []
    for u in buf:
        if u == 0:
            break
        unidades.append(u)
    return b''.join(u.to_bytes(2, 'little') for u in unidades).decode('utf-16-le', 'replace')


def caja_de(a):
    r = c.FS_RECTF()
    if not c.FPDFAnnot_GetRect(a, ctypes.byref(r)):
        return None
    return (min(r.left, r.right), min(r.bottom, r.top), max(r.left, r.right), max(r.bottom, r.top))


def renglones_de(a):
    res = []
    for k in range(min(c.FPDFAnnot_CountAttachmentPoints(a), 2000)):
        q = c.FS_QUADPOINTSF()
        if c.FPDFAnnot_GetAttachmentPoints(a, k, ctypes.byref(q)):
            xs, ys = [q.x1, q.x2, q.x3, q.x4], [q.y1, q.y2, q.y3, q.y4]
            if max(xs) > min(xs) and max(ys) > min(ys):
                res.append((min(xs), min(ys), max(xs), max(ys)))
    return res


def hexa(r, g, b):
    return '#%02X%02X%02X' % (min(r, 255), min(g, 255), min(b, 255))


def del_dibujo(objetos, nivel):
    for o in objetos:
        t = c.FPDFPageObj_GetType(o)
        if t == c.FPDF_PAGEOBJ_PATH:
            modo, trazo = ctypes.c_int(), ctypes.c_int()
            if not c.FPDFPath_GetDrawMode(o, ctypes.byref(modo), ctypes.byref(trazo)):
                continue
            R, G, B, A = (ctypes.c_uint() for _ in range(4))
            if modo.value and c.FPDFPageObj_GetFillColor(o, *(ctypes.byref(x) for x in (R, G, B, A))):
                return hexa(R.value, G.value, B.value)
            if trazo.value and c.FPDFPageObj_GetStrokeColor(o, *(ctypes.byref(x) for x in (R, G, B, A))):
                return hexa(R.value, G.value, B.value)
        elif t == c.FPDF_PAGEOBJ_FORM and nivel < 4:
            hijos = [c.FPDFFormObj_GetObject(o, i) for i in range(min(c.FPDFFormObj_CountObjects(o), 64))]
            r = del_dibujo([h for h in hijos if h], nivel + 1)
            if r:
                return r
    return None


def color_de(a):
    R, G, B, A = (ctypes.c_uint() for _ in range(4))
    if c.FPDFAnnot_GetColor(a, c.FPDFANNOT_COLORTYPE_Color, *(ctypes.byref(x) for x in (R, G, B, A))):
        return hexa(R.value, G.value, B.value)
    objetos = [c.FPDFAnnot_GetObject(a, i) for i in range(min(c.FPDFAnnot_GetObjectCount(a), 64))]
    return del_dibujo([o for o in objetos if o], 0) or ''


def texto_debajo(tp, cajas):
    partes = []
    for x0, y0, x1, y1 in cajas[:400]:
        n = c.FPDFText_GetBoundedText(tp, x0, y1, x1, y0, None, 0)
        if n <= 0:
            continue
        buf = (ctypes.c_ushort * (n + 1))()
        m = c.FPDFText_GetBoundedText(tp, x0, y1, x1, y0, buf, n + 1)
        unidades = []
        for u in list(buf)[:max(0, m)]:
            if u == 0:
                break
            unidades.append(u)
        t = b''.join(u.to_bytes(2, 'little') for u in unidades).decode('utf-16-le', 'replace').strip()
        if t:
            partes.append(t)
    return ' '.join(partes)


def uno(v):
    return '%.1f' % (v + 0.0)


def letra_de_da(da):
    partes = da.split()
    tamano = color = None
    for i, x in enumerate(partes):
        try:
            if x == 'Tf' and i >= 1 and 0 < float(partes[i - 1]) < 1000:
                tamano = float(partes[i - 1])
            if x == 'rg' and i >= 3:
                rgb = [float(v) for v in partes[i - 3:i]]
                color = hexa(*[max(0, min(255, int(round(v * 255)))) for v in rgb])
            if x == 'g' and i >= 1:
                v = float(partes[i - 1])
                color = hexa(*[max(0, min(255, int(round(v * 255))))] * 3)
        except ValueError:
            pass
    return tamano, color


def franjas(cajas):
    """Marcas.franjas (Marcas.swift, 0.48.1): los renglones de un resaltado tal como los pinta la Mesa. La misma regla,
    paso a paso y en el mismo orden (si cambia allí, cambia aquí): los trozos de un mismo renglón (se pisan en altura al
    menos la mitad del más bajo) en una franja, con la altura de todos y sus tramos unidos donde se tocan; dos renglones que
    se pisan, también a lo ancho, partidos por la mitad de lo que se pisan, antes los más cercanos. (x0, y0, x1, y1)"""
    grupos = []                                 # [abajo, arriba, tramos, orden]
    for x0, y0, x1, y1 in list(cajas)[:2000]:
        x0, x1, y0, y1 = min(x0, x1), max(x0, x1), min(y0, y1), max(y0, y1)
        if not (x1 - x0 > 0 and y1 - y0 > 0 and all(math.isfinite(v) for v in (x0, y0, x1, y1))):
            continue
        for g in grupos:
            pisa = min(g[1], y1) - max(g[0], y0)
            menor = min(y1 - y0, g[1] - g[0])
            if pisa >= 0.5 * menor:
                g[0], g[1] = min(g[0], y0), max(g[1], y1)
                g[2].append((x0, x1))
                break
        else:
            grupos.append([y0, y1, [(x0, x1)], len(grupos)])
    for g in grupos:
        unidos = []
        for a, b in sorted(g[2]):
            if unidos and a <= unidos[-1][1]:
                unidos[-1][1] = max(unidos[-1][1], b)
            else:
                unidos.append([a, b])
        g[2] = [tuple(t) for t in unidos]
    grupos.sort(key=lambda g: (-(g[0] + g[1]), g[3]))      # de arriba abajo; a igualdad, en el orden en que salieron

    def a_lo_ancho(g, h):
        return any(min(x[1], y[1]) - max(x[0], y[0]) > 0 for x in g[2] for y in h[2])

    max_alto = max((g[1] - g[0] for g in grupos), default=0)
    pares = []
    for i in range(len(grupos)):
        j = i + 1
        while j < len(grupos):
            d = (grupos[i][0] + grupos[i][1] - grupos[j][0] - grupos[j][1]) / 2
            if d > max_alto:
                break
            pares.append((d, i, j))
            j += 1
    for _, i, j in sorted(pares):
        if grupos[i][0] < grupos[j][1] and a_lo_ancho(grupos[i], grupos[j]):
            m = (grupos[i][0] + grupos[j][1]) / 2
            grupos[i][0] = m
            grupos[j][1] = m
    return [(a, g[0], b, g[1]) for g in grupos if g[1] > g[0] for a, b in g[2] if b > a]


def leer(p, pagina, escondidas=frozenset()):
    res, con_texto = [], []
    for i in range(min(c.FPDFPage_GetAnnotCount(p), 5000)):
        a = c.FPDFPage_GetAnnot(p, i)
        if not a:
            continue
        try:
            clase = CLASES.get(c.FPDFAnnot_GetSubtype(a))
            tipo = TIPOS.get(clase, 'otra') if clase else None
            rect = caja_de(a)
            if not clase or rect is None:
                continue
            nm = texto_de(a, 'NM').strip()
            ident = nm or 'p%d-%s-%s' % (pagina, clase, ','.join(uno(v) for v in rect))
            cajas = [rect]
            debajo = cajas
            if tipo in DE_LINEAS:
                cajas = renglones_de(a) or cajas
                debajo = cajas
                if clase == 'Highlight':                      # 0.48.1: los renglones que pinta la Mesa
                    cajas = franjas(cajas) or cajas
            m = {'id': ident, 'clase': clase, 'tipo': tipo, 'lineas': [(pagina, cj) for cj in cajas], 'color': color_de(a),
                 'comentario': texto_de(a, 'Contents'), 'texto': '', 'autor': texto_de(a, 'T'), 'tamano': None,
                 'oculta': bool(c.FPDFAnnot_GetFlags(a) & 2) and i not in escondidas}
            if tipo == 'texto':
                m['texto'], m['comentario'] = m['comentario'], ''
                tam, col = letra_de_da(texto_de(a, 'DA'))
                m['tamano'] = tam if tam is not None else 12
                m['color'] = col or ''
            if tipo in DE_LINEAS:
                con_texto.append((len(res), debajo))
            res.append(m)
        finally:
            c.FPDFPage_CloseAnnot(a)
    if con_texto:
        tp = c.FPDFText_LoadPage(p)
        for k, cajas in con_texto:
            res[k]['texto'] = texto_debajo(tp, cajas)
        c.FPDFText_ClosePage(tp)
    return res


def homogeneizar(p, pagina=1, diario=(), originales=None, ocultas=frozenset()):
    """Como AnotacionesPDFium.homogeneizar (0.49), con los colores de MESA (aquí escritos; la regla se prueba aparte): las de
    texto se esconden a PDFium y se devuelven para pintarlas (forma, franjas, rgb, opacidad), como hace la Mesa; las del
    diario cambiadas, como dice él, y las borradas, escondidas. `diario`: [(id, 'dibujo', marca) | (id, 'comentario', texto)
    | (id, 'borrada', None)], en orden; `originales`: el /F y el id de la primera vez (AnotacionesPDFium.Primera: al dibujar
    la página, PDFium agranda el /Rect de los trazos a mano, y con él cambiaría su id de respaldo). Desde la 0.51, también
    las notas (todas) y los cuadros de texto cambiados o en `ocultas` (DiarioMarcas.ocultas: esas no se pintan).
    Devuelve (cuántas del PDF pinta la Mesa, lo que pinta, los números de las anotaciones que esconde)"""
    cambios = {ident: (clase_cambio, valor) for ident, clase_cambio, valor in diario}
    originales = {} if originales is None else originales
    hechas, pintadas, escondidas = 0, [], set()
    for i in range(min(c.FPDFPage_GetAnnotCount(p), 5000)):
        a = c.FPDFPage_GetAnnot(p, i)
        try:
            clase = CLASES.get(c.FPDFAnnot_GetSubtype(a))
            rect = caja_de(a)
            if not clase or rect is None:
                continue
            ahora = c.FPDFAnnot_GetFlags(a)
            primera = i not in originales
            nm = texto_de(a, 'NM').strip()
            if primera:
                originales[i] = (ahora, nm or 'p%d-%s-%s' % (pagina, clase, ','.join(uno(v) for v in rect)))
            original, ident = originales[i]
            en_fichero = bool(original & 2)
            cambio = cambios.get(ident)
            esconder = en_fichero or (cambio is not None and cambio[0] == 'borrada')
            forma = FORMAS.get(clase)
            oculta = ident in ocultas
            de_la_mesa = bool(forma) and (forma != 'texto' or oculta or (cambio is not None and cambio[0] == 'dibujo'))
            if de_la_mesa:
                esconder = True
                if not en_fichero and not oculta and (cambio is None or cambio[0] == 'comentario'):
                    r, g, b, al = MESA[nm] if nm else MESA_CLASE[clase]
                    cajas = (renglones_de(a) if forma in DE_RENGLONES else []) or [rect]
                    rs = franjas(cajas) if forma == 'resaltado' else cajas
                    if rs:
                        pintadas.append((forma, rs, (r, g, b), OPACIDAD_RESALTADO if forma == 'resaltado' else 1.0))
                        hechas += 1
                    if primera and c.FPDFAnnot_SetAP(a, c.FPDF_ANNOT_APPEARANCEMODE_NORMAL, None):
                        c.FPDFAnnot_SetColor(a, c.FPDFANNOT_COLORTYPE_Color, r, g, b, al)
            quiero = (original | 2) if esconder else original
            if quiero != ahora:
                c.FPDFAnnot_SetFlags(a, quiero)
            if esconder and not en_fichero:
                escondidas.add(i)
        finally:
            c.FPDFPage_CloseAnnot(a)
    for ident, clase_cambio, m in diario:
        if clase_cambio == 'dibujo' and ident not in ocultas:
            x = pintada(m, pagina)
            if x:
                pintadas.append(x)
    return hechas, pintadas, escondidas


def pintada(m, pagina):
    """Marcas.pintada: una marca del diario como la pinta la Mesa en una página (aquí, con el color tal cual: los del diario
    de prueba ya son de la Mesa)"""
    forma = FORMAS.get(m['clase'])
    cajas = [cj for p, cj in m['lineas'] if p == pagina]
    if not forma or not cajas:
        return None
    rgb = tuple(int(m['color'][k:k + 2], 16) for k in (1, 3, 5))
    if forma in ('nota', 'texto'):
        return (forma, cajas[:1], rgb, 1.0)
    return (forma, franjas(cajas) if forma == 'resaltado' else cajas, rgb, OPACIDAD_RESALTADO if forma == 'resaltado' else 1.0)


def cuadrado_nota(caja):
    """IconoNota.cuadrado: el del icono, en la esquina de arriba a la izquierda del recuadro de la nota"""
    x0, y0, x1, y1 = caja
    lado = max(10, min(32, min(x1 - x0, y1 - y0)))
    return (x0, y1 - lado, x0 + lado, y1)


def en_nota(caja, x, y, pixel):
    """Qué hay del icono de una nota en un punto del PDF (una página sin girar): 'relleno', 'renglon' o None (fuera de él);
    cerca de un borde (a menos de medio filo y un píxel, `pixel` puntos), se para: esos puntos no se miran"""
    q0, _, q1, q3 = cuadrado_nota(caja)
    lado = q1 - q0
    g = NOTA_GRUESO * lado
    d = lado - g                                    # el cuadrado de dentro (IconoNota.dibujar: insetBy g/2)
    u, v = (x - (q0 + g / 2)) / d, ((q3 - g / 2) - y) / d
    m = (g / 2 + pixel) / d
    cx0, cy0, cx1, cy1 = NOTA_CUERPO
    if not (cx0 - m <= u <= cx1 + m and cy0 - m <= v <= 1 + m):
        return None
    if not (cx0 + m < u < cx1 - m and cy0 + m < v < cy1 - m):
        raise ValueError(f'punto de la nota demasiado cerca de su borde: ({x}, {y})')
    for yr in NOTA_RENGLONES:
        cerca_raya = abs(v - yr) < m and NOTA_DESDE - m < u < NOTA_HASTA + m
        if cerca_raya:
            if abs(v - yr) < (g / 2 - pixel) / d and NOTA_DESDE + m < u < NOTA_HASTA - m:
                return 'renglon'
            raise ValueError(f'punto de la nota demasiado cerca de un renglón: ({x}, {y})')
    return 'relleno'


def trazos(forma, rs):
    """PintorMarcas.trazos: lo que se rellena de una marca (x0, y0, x1, y1)"""
    if forma == 'resaltado':
        return rs
    if forma == 'subrayado':
        return [(x0, y0 + SUBIDA - GRUESO / 2, x1, y0 + SUBIDA + GRUESO / 2) for x0, y0, x1, y1 in rs]
    return [(x0, (y0 + y1) / 2 - GRUESO / 2, x1, (y0 + y1) / 2 + GRUESO / 2) for x0, y0, x1, y1 in rs]


def cerca(a, b, e=0.01):
    """Si dos listas de recuadros son iguales, con un margen (los cuadriláteros de PDFium van en float de 32 bits)"""
    return len(a) == len(b) and all(abs(u - v) <= e for r, t in zip(a, b) for u, v in zip(r, t))


def pintado(rgb, x, y, pintadas):
    """El color que deja PintorMarcas en un punto (x, y del PDF) de dentro de lo que rellena (lejos de los bordes, donde no
    cuenta el suavizado): cada marca que lo cubre, una vez, en orden; un resaltado multiplica su color con su opacidad,
    un subrayado o un tachado lo pone encima (opaco)"""
    r, g, b = (float(v) for v in rgb)
    for forma, rs, (cr, cg, cb), alfa in pintadas:
        if forma == 'nota':                         # 0.51: su icono, opaco
            que = en_nota(rs[0], x, y, PIXEL)
            if que == 'relleno':
                r, g, b = float(cr), float(cg), float(cb)
            elif que == 'renglon':
                r, g, b = (math.floor(k / 255 * NOTA_OSCURO * 255 + 0.5) for k in (cr, cg, cb))
            continue
        if forma == 'texto':                        # 0.51: su letra no se mira aquí
            x0, y0, x1, y1 = rs[0]
            if x0 <= x <= x1 and y0 <= y <= y1:
                raise ValueError(f'punto dentro de un cuadro de texto que pinta la Mesa: ({x}, {y})')
            continue
        if not any(x0 <= x <= x1 and y0 <= y <= y1 for x0, y0, x1, y1 in trazos(forma, rs)):
            continue
        if forma == 'resaltado':
            r, g, b = (v * (1 - alfa + alfa * k / 255) for v, k in ((r, cr), (g, cg), (b, cb)))
        else:
            r, g, b = (v * (1 - alfa) + alfa * k for v, k in ((r, cr), (g, cg), (b, cb)))
    return tuple(int(round(v)) for v in (r, g, b))


def juntar(sueltas):
    lista, sitio = [], {}
    for m in sueltas:
        if m['id'] in sitio:
            e = lista[sitio[m['id']]]
            e['lineas'] = e['lineas'] + m['lineas']
            if m['texto']:
                e['texto'] = (e['texto'] + ' ' if e['texto'] else '') + m['texto']
            continue
        sitio[m['id']] = len(lista)
        lista.append(dict(m))
    return lista


def geometria(p):
    r = c.FS_RECTF()
    c.FPDF_GetPageBoundingBox(p, ctypes.byref(r))
    return (min(r.left, r.right), min(r.bottom, r.top), max(r.left, r.right), max(r.bottom, r.top)), c.FPDFPage_GetRotation(p) * 90


# ---------------------------------------------------------------- Swift
def cadena(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'


def n2(v):
    return ('%.4f' % v).rstrip('0').rstrip('.')


def rect_swift(r):
    x0, y0, x1, y1 = r
    return f'cj({n2(x0)}, {n2(y0)}, {n2(x1)}, {n2(y1)})'


def marca_swift(m):
    lineas = ', '.join(f'li({p}, {n2(x0)}, {n2(y0)}, {n2(x1)}, {n2(y1)})' for p, (x0, y0, x1, y1) in m['lineas'])
    tam = 'nil' if m['tamano'] is None else n2(m['tamano'])
    return (f'    ma({cadena(m["id"])}, {cadena(m["clase"])}, {cadena(m["tipo"])}, [{lineas}], {cadena(m["color"])},\n'
            f'       {cadena(m["comentario"])}, {cadena(m["texto"])}, {cadena(m["autor"])}, {tam}, {str(m["oculta"]).lower()}),')


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('--salida', default=os.path.join(RAIZ, 'app', 'mac', 'Pruebas', 'CasosMarcas.swift'))
    ap.add_argument('--pdf', help='guardar también el PDF de prueba aquí, para mirarlo')
    a = ap.parse_args()
    if str(pdfium.PDFIUM_INFO) != casos_motor.version_fijada():
        sys.exit(f'Este PDFium es {pdfium.PDFIUM_INFO} y la app usa {casos_motor.version_fijada()} (app/mac/pdfium.conf): '
                 'corre el script con el Python de scripts/visor/pdfium_nube.sh.')
    datos, puntos = pdf_de_prueba()
    puntos = dict(puntos, trazo=PUNTO_TRAZO)        # 0.49: el trazo a mano, de PDFium (para ver que vuelve sin el diario)
    if a.pdf:
        with open(a.pdf, 'wb') as f:
            f.write(datos)
    with tempfile.NamedTemporaryFile(suffix='.pdf', delete=False) as f:
        f.write(datos)
        ruta = f.name
    # 1) el documento con el color de su programa (otro FPDF_DOCUMENT, como MotorPDFium.leerMarcas)
    doc = c.FPDF_LoadDocument(ruta.encode(), None)
    sueltas, geometrias = [], {}
    for k in range(c.FPDF_GetPageCount(doc)):
        p = c.FPDF_LoadPage(doc, k)
        suyas = leer(p, k + 1)
        if suyas:
            sueltas += suyas
            geometrias[k + 1] = geometria(p)
        c.FPDF_ClosePage(p)
    c.FPDF_CloseDocument(doc)
    documento = juntar(sueltas)
    # 2) la página 1 con el dibujo de la Mesa (DocumentoPDFium: al cargarla, homogeneizar; luego, leer y dibujar)
    pdf = pdfium.PdfDocument(ruta)
    p = pdf[0]
    originales = {}
    hechas, pintadas, escondidas = homogeneizar(p.raw, 1, (), originales)
    pagina1 = leer(p.raw, 1, escondidas)
    escala = 2
    alto = p.get_height()

    def pixeles_de(lista, pts):
        img = p.render(scale=escala, may_draw_forms=False, draw_annots=True).to_pil().convert('RGB')
        r = []
        for nombre, (x, y) in pts.items():
            px, py = int(x * escala), int((alto - y) * escala)
            # el color, el del centro del píxel (0.51: el icono de las notas tiene renglones de poco más de dos píxeles)
            r.append((nombre, px, py) + pintado(img.getpixel((px, py)), (px + 0.5) / escala, alto - (py + 0.5) / escala, lista))
        return r

    # 0.51: el icono de la nota (su relleno, arriba en medio, y su primer renglón) y un píxel oscuro del cuadro de texto, que
    # dibuja PDFium (el primero de arriba abajo dentro de su recuadro, en la página tal como la dibuja)
    nota = [m for m in pagina1 if m['clase'] == 'Text'][0]
    q0, _, q1, q3 = cuadrado_nota(nota['lineas'][0][1])
    g = NOTA_GRUESO * (q1 - q0)
    dentro = (q1 - q0) - g
    puntos['nota'] = (q0 + g / 2 + 0.5 * dentro, q3 - g / 2 - 0.17 * dentro)
    puntos['nota, su renglón'] = (q0 + g / 2 + 0.5 * dentro, q3 - g / 2 - NOTA_RENGLONES[0] * dentro)
    cuadro = [m for m in pagina1 if m['clase'] == 'FreeText'][0]
    x0, y0, x1, y1 = cuadro['lineas'][0][1]
    base = p.render(scale=escala, may_draw_forms=False, draw_annots=True).to_pil().convert('RGB')
    oscuro = next(((px, py) for py in range(int((alto - y1) * escala), int((alto - y0) * escala))
                   for px in range(int(x0 * escala), int(x1 * escala)) if max(base.getpixel((px, py))) < 100), None)
    if oscuro is None:
        sys.exit('PDFium ya no dibuja el cuadro de texto del PDF de prueba')
    puntos['cuadro de texto'] = (oscuro[0] / escala + 0.25, alto - oscuro[1] / escala - 0.25)
    pixeles = pixeles_de(pintadas, puntos)
    # 3) 0.49: la misma página otra vez, con un diario (DocumentoPDFium.ponerDiario y prepararMarcas de nuevo)
    por_id = {m['id']: m for m in pagina1}
    trazo = [m for m in pagina1 if m['clase'] == 'Ink'][0]
    verde = dict(por_id['tcee-1'], color='#6FCF97')
    nuevo = {'id': 'nuevo-1', 'clase': 'StrikeOut', 'tipo': 'tachado', 'lineas': [(1, NUEVO_TACHADO)], 'color': '#E03131',
             'comentario': '', 'texto': '', 'autor': '', 'tamano': None, 'oculta': False}
    # 0.51: el cuadro de texto, movido (como lo deja MesaLectura.soltarMarca: con el dibujo de la Mesa)
    movido = dict(cuadro, lineas=[(1, CUADRO_MOVIDO)], color='#1C1C1F')
    diario = [('tcee-1', 'dibujo', verde), ('mensaje-1', 'borrada', None), (trazo['id'], 'borrada', None),
              ('nuevo-1', 'dibujo', nuevo), (nota['id'], 'comentario', 'Ahora otra'), (cuadro['id'], 'dibujo', movido)]
    ocultas = [nota['id']]                          # 0.51: la nota, escondida (como mientras se arrastra)
    antes_trazo = [x[3:] for x in pixeles if x[0] == 'trazo'][0]
    hechas_otra, pintadas_diario, escondidas_diario = homogeneizar(p.raw, 1, diario, originales, frozenset(ocultas))
    medio = ((NUEVO_TACHADO[0] + NUEVO_TACHADO[2]) / 2, (NUEVO_TACHADO[1] + NUEVO_TACHADO[3]) / 2 + 0.2)
    pixeles_diario = pixeles_de(pintadas_diario, {'resaltado, ahora verde': puntos['resaltado'],
                                                   'mensaje, borrado': puntos['mensaje'], 'trazo, borrado': PUNTO_TRAZO,
                                                   'tachado nuevo': medio, 'subrayado, como estaba': puntos['subrayado'],
                                                   'cuadro de texto, movido: su sitio de antes': puntos['cuadro de texto'],
                                                   'nota, escondida': puntos['nota']})
    pdf.close()
    os.unlink(ruta)

    # lo que el PDF tiene que tener para que las pruebas prueben algo
    tipos = sorted({m['tipo'] for m in documento})
    solapado = [m for m in documento if m['id'] == 'solapado']
    def color_en(lista, nombre):
        return [x[3:] for x in lista if x[0] == nombre]
    if (tipos != ['nota', 'otra', 'resaltado', 'subrayado', 'tachado', 'texto'] or len(documento) != 9 or hechas != 6
            or not solapado or not cerca([cj for _, cj in solapado[0]['lineas']], franjas(CASOS_FRANJAS[0]))
            or len(pintadas) != 6 or len(escondidas) != 6 or hechas_otra != 3 or min(antes_trazo) > 200
            or color_en(pixeles_diario, 'trazo, borrado') != [(255, 255, 255)]
            or color_en(pixeles, 'nota') != [MESA_CLASE['Text'][:3]] or max(color_en(pixeles, 'cuadro de texto')[0]) > 120
            or color_en(pixeles_diario, 'cuadro de texto, movido: su sitio de antes') != [(255, 255, 255)]
            or color_en(pixeles_diario, 'nota, escondida') != [(255, 255, 255)]
            or len(escondidas_diario) != len(escondidas) + 2          # 0.51: y el trazo a mano y el cuadro de texto
            or [m['color'] for m in pagina1 if m['clase'] == 'Text'] != ['#F2C94C']
            or len([m for m in documento if m['id'] == 'tcee-3'][0]['lineas']) != 2
            or [m['color'] for m in documento if m['id'] == 'tcee-1'] != ['#FFC100']
            or [m['color'] for m in pagina1 if m['id'] == 'tcee-1'] != ['#F2C94C']
            or not [m for m in documento if m['id'] == 'tcee-1'][0]['texto'].startswith('Una linea resaltada')):
        sys.exit(f'El PDF de prueba de las marcas ya no da lo previsto: {tipos}, {len(documento)} marcas, {hechas} cambiadas, '
                 f'{[(m["id"], m["color"], m["texto"]) for m in documento]}')
    hoy = datetime.date.today().isoformat()
    origen = f'PDFium {pdfium.PDFIUM_INFO}, pypdfium2 {metadata.version("pypdfium2")}, {hoy}'
    b64 = base64.b64encode(datos).decode('ascii')
    s = ['// Generado por scripts/visor/casos_marcas.py: no editar a mano (se rehace con ese script).',
         f'// Casos sacados de {origen}.',
         '// 0.48 (F4): el PDF de prueba de las marcas (dos páginas con anotaciones como las de Acrobat, Vista Previa y la Mesa)',
         '// y lo que el motor tiene que dar con él. Los usa app/mac/Pruebas/PruebasMarcas.swift.',
         '',
         'import CoreGraphics',
         '',
         'private func cj(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> CGRect {',
         '    CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)',
         '}',
         'private func li(_ p: Int, _ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> LineaMarca {',
         '    LineaMarca(pagina: p, caja: CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0))',
         '}',
         'private func ma(_ id: String, _ clase: String, _ tipo: String, _ lineas: [LineaMarca], _ color: String, _ comentario: String,',
         '                _ texto: String, _ autor: String, _ tamano: Double?, _ oculta: Bool) -> MarcaPDF {',
         '    MarcaPDF(id: id, clase: clase, tipo: tipo, lineas: lineas, color: color, comentario: comentario, texto: texto,',
         '             autor: autor, tamano: tamano, oculta: oculta)',
         '}',
         '',
         f'let origenCasosMarcas = {cadena(origen)}',
         '',
         'let pdfMarcasBase64 = ""']
    s += [f'    + "{b64[i:i + 100]}"' for i in range(0, len(b64), 100)]
    s += ['', '/// MotorPDFium.leerMarcas de las dos páginas, ya juntas (Marcas.juntar): el color, el de su programa',
          'let marcasDocumentoPrueba: [MarcaPDF] = [']
    s += [marca_swift(m) for m in documento]
    s += [']', '', '/// DocumentoPDFium.marcas(pagina: 1): el color de los resaltados, subrayados y tachados, ya el de la Mesa',
          'let marcasPagina1Prueba: [MarcaPDF] = [']
    s += [marca_swift(m) for m in pagina1]
    s += [']', '', '/// La geometría de las páginas con marcas: caja efectiva y giro',
          'let geometriasMarcasPrueba: [Int: GeometriaPagina] = [']
    for k in sorted(geometrias):
        (x0, y0, x1, y1), giro = geometrias[k]
        s.append(f'    {k}: GeometriaPagina(caja: CGRect(x: {n2(x0)}, y: {n2(y0)}, width: {n2(x1 - x0)}, height: {n2(y1 - y0)}), giro: {giro}),')
    s += [']', '', '/// 0.48.1: casos de Marcas.franjas (entrada y lo esperado, de la regla de casos_marcas.py), en el espacio del PDF',
          'let casosFranjas: [([CGRect], [CGRect])] = [']
    for entrada in CASOS_FRANJAS:
        s.append(f'    ([{", ".join(rect_swift(r) for r in entrada)}],')
        s.append(f'     [{", ".join(rect_swift(r) for r in franjas(entrada))}]),')
    s += [']', '', f'/// Las marcas de la página 1 que toma AnotacionesPDFium.homogeneizar (desde la 0.48.1, los resaltados, para '
          'pintarlos la Mesa)', f'let homogeneizadasPagina1Prueba = {hechas}', '',
          f'/// La página 1 dibujada a escala {escala} con el dibujo de la Mesa (los resaltados, pintados por ella): (qué es, x, y, r, g, b) en píxeles desde arriba a la izquierda',
          f'let escalaPixelesMarcas = {escala}.0',
          'let pixelesMarcasPrueba: [(String, Int, Int, Int, Int, Int)] = [']
    s += [f'    ({cadena(n)}, {x}, {y}, {r}, {g}, {b}),' for n, x, y, r, g, b in pixeles]
    s += [']', '', '/// 0.49: un diario para la página 1: el resaltado de Acrobat, ahora verde; el mensaje y el trazo a mano, borrados; '
          'un tachado nuevo; el comentario de la nota; desde la 0.51, el cuadro de texto, movido, y la nota, escondida',
          'let diarioMarcasPrueba: DiarioMarcas = {', '    var d = DiarioMarcas()']
    for ident, clase_cambio, valor in diario:
        if clase_cambio == 'dibujo':
            s.append(f'    d.poner({cadena(ident)}, .dibujo(')
            s.append(marca_swift(valor).rstrip(',') + '))')
        elif clase_cambio == 'comentario':
            s.append(f'    d.poner({cadena(ident)}, .comentario({cadena(valor)}))')
        else:
            s.append(f'    d.poner({cadena(ident)}, .borrada)')
    for ident in ocultas:
        s.append(f'    d.ocultar({cadena(ident)}, true)')
    s += ['    return d', '}()', '',
          f'/// 0.49: la página 1 dibujada otra vez a escala {escala}, con ese diario',
          'let pixelesDiarioPrueba: [(String, Int, Int, Int, Int, Int)] = [']
    s += [f'    ({cadena(n)}, {x}, {y}, {r}, {g}, {b}),' for n, x, y, r, g, b in pixeles_diario]
    s += [']', '']
    with open(a.salida, 'w', encoding='utf-8') as f:
        f.write('\n'.join(s))
    print(f'{a.salida}: {len(documento)} marcas del documento, {len(pagina1)} de la página 1, {hechas} cambiadas; '
          f'píxeles {[(n, r, g, b) for n, _, _, r, g, b in pixeles]}; con el diario {[(n, r, g, b) for n, _, _, r, g, b in pixeles_diario]}')


if __name__ == '__main__':
    main()
